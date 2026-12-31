# Runbook: dev cluster

Bring the cluster up, prove it works, tear it down. About 3 hours, one sitting,
roughly $0.35 an hour. Everything runs on the build machine inside tmux, unless
marked otherwise.

## 1. Bring up

```bash
cd ~/eks-platform && git pull
echo "api_allowed_cidrs = [\"$(curl -s https://checkip.amazonaws.com)/32\"]" > terraform/envs/dev/local.auto.tfvars
make tf-plan
terraform -chdir=terraform/envs/dev show -no-color dev.tfplan | grep "^Plan:"
```

Expect 65 to add. Billing starts with the next command.

```bash
make tf-apply
aws eks update-kubeconfig --region us-east-1 --name eks-platform-dev
kubectl get nodes
kubectl -n kube-system get pods
```

Expect two nodes `Ready` and every pod `Running`.

## 2. Install ArgoCD and hand it the repo

```bash
kubectl apply --server-side -k kubernetes/argocd/install
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=5m
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=5m
kubectl apply -f kubernetes/argocd/root.yaml
kubectl -n argocd get applications -w
```

Expect `karpenter`, then `karpenter-config`, then `sample-app` to become
`Synced` and `Healthy`. Ctrl+C to leave the watch.

## 3. Prove it

| Claim | Command | Expect |
|---|---|---|
| GitOps works | `kubectl -n argocd get applications` | All Synced and Healthy |
| Karpenter launched a node | `kubectl get nodeclaims` | At least one, `READY` True |
| It is a spot node | `kubectl get nodes -L karpenter.sh/capacity-type,node.kubernetes.io/instance-type` | `spot` on the new node |
| Pod Identity works | `kubectl -n sample-app logs deploy/sample-app --tail=2` | `Hello from Parameter Store` |
| Other pods get nothing | `kubectl -n sample-app logs deploy/no-access --tail=2` | `no access` |

## 4. Tear down

The order matters. Karpenter removes its own nodes and instance profile, so it
has to stay alive until they are gone. Terraform does not know about them.

Stop ArgoCD from putting things back, then remove the app:

```bash
kubectl -n argocd patch application root --type merge -p '{"spec":{"syncPolicy":{"automated":null}}}'
kubectl -n argocd delete application sample-app --timeout=5m
```

Remove the NodePool and wait for its nodes to go:

```bash
kubectl -n argocd delete application karpenter-config --timeout=10m
until [ -z "$(kubectl get nodeclaims -o name)" ]; do echo "waiting for nodes"; sleep 10; done; echo "NODES GONE"
```

Do not continue without `NODES GONE`. Then remove the rest:

```bash
kubectl -n argocd delete application root --timeout=5m
kubectl get svc -A | grep LoadBalancer || echo "NO LOAD BALANCERS"
kubectl get pvc -A
make destroy ENV=dev CONFIRM=dev
make nat-check
```

Expect 65 destroyed and no NAT gateways.

## 5. Independent check, from CloudShell

```bash
R=us-east-1
echo "== EKS clusters"; aws eks list-clusters --region $R --query clusters --output text
echo "== Karpenter instances"; aws ec2 describe-instances --region $R --filters Name=tag-key,Values=karpenter.sh/nodepool Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId' --output text
echo "== NAT gateways"; aws ec2 describe-nat-gateways --region $R --filter Name=state,Values=pending,available,deleting,failed --query 'NatGateways[].NatGatewayId' --output text
echo "== Load balancers"; aws elbv2 describe-load-balancers --region $R --query 'LoadBalancers[].LoadBalancerName' --output text
echo "== Unattached volumes"; aws ec2 describe-volumes --region $R --filters Name=status,Values=available --query 'Volumes[].VolumeId' --output text
echo "== Unattached Elastic IPs"; aws ec2 describe-addresses --region $R --query 'Addresses[?AssociationId==null].AllocationId' --output text
echo "== EKS log groups"; aws logs describe-log-groups --region $R --log-group-name-prefix /aws/eks --query 'logGroups[].logGroupName' --output text
echo DONE
```

Every heading should be empty. Check Cost Explorer the next morning.

## 6. When something fails

| Problem | Do this |
|---|---|
| Apply fails | Read the error first. Fix it, plan again, apply again. Terraform continues from what it already built. |
| `Error acquiring the state lock` | Make sure no other run is active, then `terraform -chdir=terraform/envs/dev force-unlock <LOCK_ID>`. |
| `Unauthorized` from kubectl | `aws sts get-caller-identity`. Only the build machine's role has an access entry. |
| kubectl times out | The machine's IP changed. Rewrite `local.auto.tfvars` as in section 1, plan and apply. |
| Sample app stays `Pending` | `kubectl describe nodeclaims`, then `kubectl -n kube-system logs deploy/karpenter --tail=30`. |
| Destroy fails on a subnet or security group | Something Terraform does not own is still attached. Run section 5, delete what it finds, destroy again. |
| Destroy fails on the Karpenter node role | An instance profile was left behind. Remove the role from it, delete it, destroy again. |
| Build machine is lost | State is in S3. Clone the repo in CloudShell, install Terraform, create `local.auto.tfvars` and run the destroy there. |
