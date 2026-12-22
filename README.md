# NexusRMM Releases

One-click installer:

```bash
curl -fsSL https://raw.githubusercontent.com/Ceyeberkepp/NexusRMM-Releases/main/install.sh | sh
```

Installs missing prerequisites (curl, ca-certificates, tar, sha256sum),
downloads the bundle for your architecture and its published SHA-256,
verifies the checksum before extracting (fails closed on a missing or
mismatched checksum), and runs the installer. Then open the web GUI
and create the first account. No Docker, no preinstalled Node/PostgreSQL,
no operator keys.
