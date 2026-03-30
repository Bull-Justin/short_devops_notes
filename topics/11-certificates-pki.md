# 11. Certificates & PKI

## Fundamentals
- Asymmetric cryptography: public key encrypts, private key decrypts (or sign/verify)
- X.509 certificate structure: Subject, Issuer, SANs, validity period, public key, signature
- Certificate chain: leaf → intermediate CA(s) → root CA
- Trust store — OS / browser / JVM trust anchors
- Certificate transparency (CT) logs

## Certificate Lifecycle

```
1. Generate private key (RSA 2048/4096 or ECDSA P-256/P-384)
2. Create Certificate Signing Request (CSR) — embeds public key + metadata
3. CA validates identity and signs CSR → issues certificate
4. Install certificate + private key on server
5. Monitor expiry, renew before expiry (typically 30–60 days before)
6. Rotate and revoke old certificate (CRL / OCSP)
```

## Creating Certificates with OpenSSL

```bash
# Generate private key
openssl genrsa -out server.key 4096

# Create CSR
openssl req -new -key server.key -out server.csr \
  -subj "/CN=myapp.example.com/O=MyOrg/C=US"

# Self-signed (dev only)
openssl req -x509 -newkey rsa:4096 -keyout key.pem -out cert.pem \
  -days 365 -nodes -subj "/CN=localhost"

# Inspect a certificate
openssl x509 -in cert.pem -text -noout

# Check expiry
openssl x509 -enddate -noout -in cert.pem

# Verify chain
openssl verify -CAfile ca-bundle.crt server.crt

# Test TLS handshake
openssl s_client -connect myapp.example.com:443 -servername myapp.example.com
```

## Let's Encrypt / ACME
- ACME protocol: HTTP-01, DNS-01, TLS-ALPN-01 challenge types
- `certbot` — automated issuance and renewal
- DNS-01 required for wildcard certs
- Auto-renewal via cron/systemd timer: `certbot renew --quiet`
- 90-day cert lifetime forces automation

## Azure Key Vault Certificates
- Key Vault can act as subscriber to DigiCert / GlobalSign (auto-renewal)
- Or import externally signed certs
- Certificate policy controls key type, validity, issuer, auto-rotation
- Notification via EventGrid on `CertificateNearExpiry`
- Reference in App Service / AKS via Key Vault CSI or managed certificate

## mTLS (Mutual TLS)
- Both client and server present certificates
- Used for service-to-service auth (Istio, App Gateway, API Management)

## Certificate Rotation Checklist
- [ ] New cert issued and validated before old cert expires
- [ ] Old cert revoked (OCSP/CRL updated)
- [ ] All consuming services reloaded (zero-downtime reload vs. restart)
- [ ] Monitoring alert cleared; new expiry date in monitoring

## Common Interview Questions
- What is the difference between a CA-signed and a self-signed certificate?
- Walk me through the TLS handshake.
- What is certificate pinning and what are the risks?
- How would you automate certificate renewal for 200 services?
- What is OCSP stapling?
