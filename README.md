# OpenLDAP Kubernetes Deployment

This repository contains a complete OpenLDAP deployment for Kubernetes lab environments.

## Features

- **OpenLDAP Server**: osixia/openldap:1.5.0
- **Domain**: vcf.lab
- **Admin Password**: adminpassword
- **Default User Password**: VMware1!
- **Persistent Storage**: Uses hostPath volumes
- **External Access**: NodePort service on port 30389
- **Custom Users and Groups**: Pre-configured for VCF lab

## Pre-configured Accounts

### Users
- **vcfa-01**: VCF Admin 01 (vcfa-01@vcf.lab)
- **vcfa-02**: VCF Admin 02 (vcfa-02@vcf.lab)

### Groups
- **admins**: Administrators group
- **vcf-users**: Contains vcfa-01 and vcfa-02

### Admin Account
- **Username**: admin
- **DN**: cn=admin,dc=vcf,dc=lab
- **Password**: adminpassword
- Pre-configured users and groups

## Quick Start

### 1. Deploy OpenLDAP

```bash
# Deploy everything with a single command
kubectl apply -f openldap-complete-deployment.yaml

# Wait for deployment to be ready
kubectl wait --for=condition=available --timeout=300s deployment/openldap -n ldap

# Check status
kubectl get pods -n ldap
kubectl get svc -n ldap
```

### 2. Get Node IP for External Access

```bash
# Get your node IP
kubectl get nodes -o wide

# Or use this command to get the first node's external IP
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="ExternalIP")].address}')
echo "LDAP Server: ldap://$NODE_IP:30389"
```

## Testing the Deployment

### 1. Test Admin Login

```bash
# Replace NODE_IP with your actual node IP
NODE_IP="your-node-ip"

# Test admin authentication
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "dc=vcf,dc=lab" "(objectClass=*)"
```

### 2. Test User Authentication

```bash
# Test vcfa-01 user
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=vcfa-01,ou=users,dc=vcf,dc=lab" -w VMware1! -b "dc=vcf,dc=lab" "(objectClass=person)"

# Test vcfa-02 user
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=vcfa-02,ou=users,dc=vcf,dc=lab" -w VMware1! -b "dc=vcf,dc=lab" "(objectClass=person)"
```

### 3. Browse Directory Structure

```bash
# List all organizational units
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "dc=vcf,dc=lab" "(objectClass=organizationalUnit)"

# List all users
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "ou=users,dc=vcf,dc=lab" "(objectClass=person)"

# List all groups
ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "ou=groups,dc=vcf,dc=lab" "(objectClass=groupOfNames)"
```

## Directory Structure

```
dc=vcf,dc=lab
├── cn=admin (admin user)
├── ou=users
│   ├── cn=vcfa-01
│   └── cn=vcfa-02
└── ou=groups
    ├── cn=admins
    └── cn=vcf-users
```

## Customization

### Changing Passwords

To change default passwords, edit the ConfigMap in `openldap-complete-deployment.yaml`:

1. For user passwords, modify the `userPassword` field in the LDIF
2. For admin password, modify the `LDAP_ADMIN_PASSWORD` environment variable

### Adding More Users

Add additional user entries to the `custom.ldif` in the ConfigMap:

```ldif
dn: cn=newuser,ou=users,dc=vcf,dc=lab
objectClass: inetOrgPerson
objectClass: person
objectClass: top
cn: newuser
sn: newuser
givenName: New User
displayName: New User
mail: newuser@vcf.lab
uid: newuser
userPassword: {SSHA}YourPassword!
```

### Storage Considerations

This deployment uses hostPath volumes which store data on the Kubernetes node at:

- `/mnt/data/openldap-data` - LDAP database files
- `/mnt/data/openldap-config` - LDAP configuration files

For production use, consider using proper storage classes with dynamic provisioning.

## Troubleshooting

### Check Pod Status

```bash
kubectl get pods -n ldap
kubectl describe pod -l app=openldap -n ldap
```

### View Logs

```bash
# Main container logs
kubectl logs -l app=openldap -n ldap -c openldap

# Init container logs
kubectl logs -l app=openldap -n ldap -c setup-custom-ldif
```

### Test Connectivity

```bash
# Test if LDAP port is accessible
telnet $NODE_IP 30389

# Test from within the cluster
kubectl run ldap-test --rm -it --image=osixia/openldap:1.5.0 --restart=Never -n ldap -- bash
# Then inside the pod:
# ldapsearch -x -H ldap://openldap-service:389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "dc=vcf,dc=lab"
```

### Reset Deployment

```bash
# Delete everything
kubectl delete -f openldap-complete-deployment.yaml

# Clean up persistent volumes (this will delete all data!)
sudo rm -rf /mnt/data/openldap-*

# Redeploy
kubectl apply -f openldap-complete-deployment.yaml
```

## Alternative: Individual Manifests

If you prefer to deploy components separately, use the individual manifest files in the `manifests/` directory:

```bash
# Apply in order
kubectl apply -f manifests/00-namespace.yaml
kubectl apply -f manifests/02-configmap.yaml
kubectl apply -f manifests/03-pv.yaml
kubectl apply -f manifests/03-pvc.yaml
kubectl apply -f manifests/04-service.yaml
kubectl apply -f manifests/05-deployment-simple.yaml
```

## Security Notes

This deployment is configured for lab environments with the following security considerations:

- **No TLS**: Uses plain LDAP (port 389) for simplicity
- **Weak Passwords**: Uses simple passwords suitable for lab testing
- **NodePort Service**: Exposes LDAP directly to external networks
- **hostPath Storage**: Data persists on the node filesystem

For production use, consider:

- Enabling TLS/LDAPS
- Using stronger passwords
- Implementing proper authentication
- Using network policies
- Using proper storage solutions

## Support

This configuration is tested with:

- Kubernetes 1.24+
- osixia/openldap:1.5.0
- Standard Kubernetes distributions (kubeadm, k3s, etc.)

For issues or questions, refer to the OpenLDAP and osixia/openldap documentation.

If the pod fails to start:

1. **Check pod status**: `kubectl get pods -n ldap`
2. **Check pod logs**: `kubectl logs -n ldap -l app=openldap-simple`
3. **Verify storage permissions**: Ensure `/mnt/data/openldap-*` directories exist and have proper ownership (911:911)
4. **Check PV/PVC status**: `kubectl get pv,pvc -n ldap`

## Current Status

This deployment creates a working OpenLDAP server with:

- Basic LDAP connectivity on port 30389
- Admin access with password "adminpassword"
For issues or questions, refer to the OpenLDAP and osixia/openldap documentation.