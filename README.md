# AirBind blocklist hosting

This Firebase Hosting repository serves the signed blocklist at:

`https://independent-control-layer.web.app/v1/feed.json`  
`https://independent-control-layer.web.app/v1/feed.sig`

The GitHub Actions workflow deploys Hosting when changes are pushed to `main`. The feed must be generated and committed before that deployment:

1. In the AirBind source repository, install the signing dependency:

   ```powershell
   python -m pip install -r tools\requirements.txt
   ```

2. Generate an encrypted signing key and configure the extension with the matching public key:

   ```powershell
   python tools\keygen.py --feed-url https://independent-control-layer.web.app/v1/
   ```

   Keep the private key in your user profile (`~\.airbind\feed-private.pem`), back it up offline, and never commit or share it. Rebuild the extension after the public key is added to `extension\config.json`.

3. Edit `domains.txt`, then generate the feed:

   ```powershell
   .\firebase-project\publish-feed.ps1
   ```

4. Commit the generated `public/v1/feed.json` and `public/v1/feed.sig` in this repository and push to `main`. For example:

   ```powershell
   git add public/v1/feed.json public/v1/feed.sig
   git commit -m "Publish AirBind blocklist"
   git push origin main
   ```

The Hosting configuration sets the CORS and cache headers required by the extension. The feed expires after 30 days by default, so publish an updated feed before then.

If this folder is moved outside the AirBind source repository, pass that repository's path to the publisher:

```powershell
.\publish-feed.ps1 -AirBindRoot "C:\path\to\airbind"
```
