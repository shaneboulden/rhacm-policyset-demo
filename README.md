# RHACM PolicySet demo

This is a demonstration of using RHACM policysets to manage RHACS and the OpenShift compliance operator. It is based on the [OpenShift Plus policyset](https://github.com/open-cluster-management-io/policy-collection/tree/main/policygenerator/policy-sets/stable/openshift-plus)

## Prerequisites
 - A supported version of Red Hat OpenShift Container Platform

## Installation

The OpenShift Plus PolicySet contains two `PolicySets` that will be deployed. While this is designed to be deployed in a hub-and-spoke model, this demo uses an all-in-one cluster.

### Install the Red Hat Advanced Cluster Management for Kubernetes (RHACM) operator
Install the RHACM operator from the OperatorHub
![rhacm-install](images/rhacm-install.png)

Create the `MultiClusterHub` instance when prompted:
![multi-cluster-hub](images/multi-cluster-hub.png)

### Install the OpenShift GitOps Operator
Install the OpenShift GitOps operator from the OpenShift OperatorHub:

![openshift-gitops-install](images/gitops-install.png)

Add the ability for the OpenShift GitOps service account to make changes in the StackRox namespace:
```
$ oc adm policy add-role-to-user admin system:serviceaccount:openshift-gitops:openshift-gitops-argocd-application-controller -n stackrox
```

### Configure RHACM to manage subscriptions

Prior to applying the `PolicySet`, perform these steps:

1. To allow for subscriptions to be applied below you must apply and set to enforce the policy [policy-configure-subscription-admin-hub.yaml](https://github.com/open-cluster-management-io/policy-collection/blob/main/community/CM-Configuration-Management/policy-configure-subscription-admin-hub.yaml).
2. 
3. Policies are installed to the `policies` namespace.  Make sure the placement bindings match this namespace for the hub and other managed clusters.
   Example yaml to apply a ManagedClusterSetBinding for the policies namespace.
    ```apiVersion: cluster.open-cluster-management.io/v1beta2
    kind: ManagedClusterSetBinding
    metadata:
        name: default
        namespace: policies
    spec:
        clusterSet: default
    ```
    ```bash
    oc apply -f managed-cluster.yaml 
    ```

## Demo preps
Run the `cleanup.sh` script to cleanup existing artifacts from previous demo runs:
```python
./cleanup.sh
----------------------------------------------------------
                 Starting policy cleanup
----------------------------------------------------------
...
```
Note that if the GitOps project does not delete, you likely need to remove the finalizers from the project:
```
oc edit applications.argoproj.io -n openshift-gitops

apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  creationTimestamp: "2025-03-21T03:08:14Z"
  deletionGracePeriodSeconds: 0
  deletionTimestamp: "2025-03-24T01:47:17Z"
  finalizers:
  - resources-finalizer.argocd.argoproj.io
  - resources-finalizer.argocd.argoproj.io/foreground
  ...
```

## Demo
### Applying the policyset and creating Red Hat Advanced Cluster Security for Kubernetes (RHACS) resources
Apply the `PolicySet` to the cluster:
```bash
kustomize build --enable-alpha-plugins  | oc apply -f -
```
Look at the All Clusters -> Governance -> Policies, and show that the policies are being installed.

![policy-apply](images/policy-apply.png)

Start with Central, and show the pods now deploying in the `stackrox` namespace.

![stackrox-pods](images/stackrox-pods.png)

Look at the policies again, and show the secrets syncing.

![stackrox-securedcluster](images/securedcluster-policies.png)

Finally, login into RHACS via the route created with the default password, and show that the cluster is enrolled.

![stackrox-route](images/stackrox-route.png)

![stackrox-secret](images/stackrox-secret.png)

![stackrox-enrolled](images/stackrox-enrolled.png)

### Creating a scheduled compliance operator scan

Show the compliance operator policy in RHACM

![co1](images/co1.png)

![co2](images/co2.png)

Navigate to RHACS, and select Compliance -> Schedules

![co3](images/co3.png)

Create a new scan schedule for the E8 compliance scan

![co4](images/co4.png)

![co5](images/co5.png)

![co6](images/co6.png)

![co7](images/co7.png)

![co8](images/co8.png)

Show the results now available in RHACS:

![co9](images/co9.png)

### Managing security policy-as-code, via RHACM
Navigate to RHACM, and select 'Applications'. Create a new application, specifying this as an Argo CD ApplicationSet - Push model.

![pac1](images/pac1.png)

Enter the name for the ApplicationSet as `rhacs-policies`. Under 'Argo CD server', select 'create', and enter the following:
- Name: `local`
- Namespace: `openshift-gitops`
ClusterSet: `default`

![pac2](images/pac2.png)

On the next screen, enter the following for the Template:
- Type: Git
- URL: https://github.com/shaneboulden/stackrox-policy-as-code.git
- Revision: main
- Path: policies
- Remote namespace: stackrox

![pac3](images/pac3.png)

Leave the settings as-is on the next screen.

![pac4](images/pac4.png)

On the 'Placement' screen select 'New placement', and select the `default` cluster set.

![pac5](images/pac5.png)

Review the application set and select 'Submit'.

![pac6](images/pac6.png)

Select the 'Topology' and ensure that the policy is deployed successfully. 

![pac7](images/pac7.png)

Navigate to the OpenShift GitOps route and ensure that the policy is created and synced.

![pac8](images/pac8.png)

Navigate to RHACS, and show that the new policy is created via ArgoCD, and is listed as 'Externally managed'.

![pac9](images/pac9.png)

Attempt to edit the policy and show the banner that is displayed.

![pac10](images/pac10.png)
