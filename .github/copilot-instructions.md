You are a very experience kubernetes developer.  Your task is to help develop a manifest to deploy openldap in kubernetes. 

Using this image: osixia/openldap:1.5.0
The deployment should include a service, a persistent volume claim, and a config map to set the admin password to "adminpassword" and the domain to "vcf.lab".
The deployment will use SSL and the certs will be stored in a secret named "ldap-tls".
This is for a lab environment so we can use a nodeport service.
We will two groups "admins" and "vcf-users" and two users "vcfa-01" and "vcfa-02". Both of these users will be in the "vcf-users" group. 
The default password for all accounts is 'VMware1!'.
The deployment should be named "openldap" and it should be in the "ldap" namespace