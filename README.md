# AZD CLI example.  Deploy webapp (LLM+MCP with text-to-SQL).
Need Node.js=22.13, Python=3.12, PowerShell>=7.0.  

Run **setup-local.ps1** to install local dependency.

Login to AZ CLI. `az login` and `azd config set auth.useAzCliAuth true`

Run as,
```
pwsh -NoProfile -File ./scripts/deploy.ps1 -ConfigFile ./config/deploy.json -Username 'admin' -Password 'xxxxxxxx'
```

(AI Search is deployed and ready to be used, but not used in this app.)
