#!/bin/bash

# Test script for OpenLDAP deployment validation
# This script tests the complete OpenLDAP deployment

set -e

echo "🚀 Testing OpenLDAP Kubernetes Deployment"
echo "=========================================="

# Get node IP
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
if [ -z "$NODE_IP" ]; then
    echo "❌ Could not determine node IP"
    exit 1
fi

echo "✅ Node IP: $NODE_IP"
echo "🔗 LDAP Server: ldap://$NODE_IP:30389"

# Check if deployment is ready
echo ""
echo "📋 Checking deployment status..."
kubectl get pods -n ldap
kubectl get svc -n ldap

# Wait for pod to be ready
echo ""
echo "⏳ Waiting for OpenLDAP pod to be ready..."
kubectl wait --for=condition=ready pod -l app=openldap -n ldap --timeout=300s

echo ""
echo "🧪 Running LDAP tests..."

# Test 1: Admin authentication
echo "Test 1: Admin authentication"
if ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "dc=vcf,dc=lab" -s base > /dev/null 2>&1; then
    echo "✅ Admin authentication successful"
else
    echo "❌ Admin authentication failed"
    exit 1
fi

# Test 2: List organizational units
echo "Test 2: List organizational units"
if ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "dc=vcf,dc=lab" "(objectClass=organizationalUnit)" dn | grep -q "ou=users\|ou=groups"; then
    echo "✅ Organizational units found"
else
    echo "❌ Organizational units not found"
    exit 1
fi

# Test 3: User vcfa01 authentication
echo "Test 3: User vcfa01 authentication"
if ldapsearch -x -H ldap://$NODE_IP:30389 -D "uid=vcfa01,ou=users,dc=vcf,dc=lab" -w "VMware1!" -b "uid=vcfa01,ou=users,dc=vcf,dc=lab" -s base > /dev/null 2>&1; then
    echo "✅ User vcfa01 authentication successful"
else
    echo "❌ User vcfa01 authentication failed"
    exit 1
fi

# Test 4: User vcfa02 authentication
echo "Test 4: User vcfa02 authentication"
if ldapsearch -x -H ldap://$NODE_IP:30389 -D "uid=vcfa02,ou=users,dc=vcf,dc=lab" -w "VMware1!" -b "uid=vcfa02,ou=users,dc=vcf,dc=lab" -s base > /dev/null 2>&1; then
    echo "✅ User vcfa02 authentication successful"
else
    echo "❌ User vcfa02 authentication failed"
    exit 1
fi

# Test 5: List users
echo "Test 5: List users"
USERS=$(ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "ou=users,dc=vcf,dc=lab" "(objectClass=person)" dn 2>/dev/null | grep "dn:" | wc -l)
if [ "$USERS" -ge 2 ]; then
    echo "✅ Found $USERS users"
else
    echo "❌ Expected at least 2 users, found $USERS"
    exit 1
fi

# Test 6: List groups
echo "Test 6: List groups"
GROUPS=$(ldapsearch -x -H ldap://$NODE_IP:30389 -D "cn=admin,dc=vcf,dc=lab" -w adminpassword -b "ou=groups,dc=vcf,dc=lab" "(objectClass=groupOfNames)" dn 2>/dev/null | grep "dn:" | wc -l)
if [ "$GROUPS" -ge 2 ]; then
    echo "✅ Found $GROUPS groups"
else
    echo "❌ Expected at least 2 groups, found $GROUPS"
    exit 1
fi

echo ""
echo "🎉 All tests passed!"
echo "🔗 Your OpenLDAP server is accessible at: ldap://$NODE_IP:30389"
echo "👤 Admin credentials: cn=admin,dc=vcf,dc=lab / adminpassword"
echo "👥 Test users: vcfa01, vcfa02 / VMware1!"
echo "📝 User DNs: uid=vcfa01,ou=users,dc=vcf,dc=lab, uid=vcfa02,ou=users,dc=vcf,dc=lab"