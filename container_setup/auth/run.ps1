
param(
    # OAuth2 Proxy settings
    [string]$oauth2ProxyClientId = $env:OAUTH2_PROXY_CLIENT_ID,
    # OAuth2 Proxy settings
    [string]$oauth2ProxyClientSecret = $env:OAUTH2_PROXY_CLIENT_SECRET,
    # Comma-separated list of allowed groups
    [string]$allowedGroups = $env:OAUTH2_PROXY_ALLOWED_GROUPS ?? "mcpws-user,mcpws-admin",
    # Upstream service URL
    [string]$upstreams = $env:OAUTH2_PROXY_UPSTREAMS ?? "http://portal.mcpws-local-dev-network:8100"
)

$PSNativeCommandUseErrorActionPreference = $true

$projectRoot = Resolve-Path "$PSScriptRoot"
$dockerCARoot = "/oauth2-proxy/certs"

# generate a random cookie secret
$OAUTH2_PROXY_COOKIE_SECRET = $(python -c 'import os,base64; print(base64.urlsafe_b64encode(os.urandom(32)).decode())')

# cp -a "/usr/local/share/ca-certificates/certs" "$projectRoot/data/certs"
# $CA_FILE_LIST_TEMPLATE = $(ls "$projectRoot/data/certs/" | % { "`"${dockerCARoot}/${_}`"" } ) -join ","

$ALLOWED_GROUPS_TEMPLATE = $( $allowedGroups.Split(",") | % { "`"${_}`"" } ) -join ","
$UPSTREAMS_TEMPLATE = $upstreams

Write-Host "Building oauth2-proxy with the following settings:"
Write-Host "OAUTH2_PROXY_CLIENT_ID: $oauth2ProxyClientId"
Write-Host "OAUTH2_PROXY_CLIENT_SECRET: $($oauth2ProxyClientSecret[0..3] + '********')"
Write-Host "OAUTH2_PROXY_COOKIE_SECRET: $($OAUTH2_PROXY_COOKIE_SECRET[0..3] + '********')"
Write-Host "ALLOWED_GROUPS: $allowedGroups"
Write-Host "UPSTREAMS: $upstreams"
Write-Host "TENANT_TEMPLATE: $env:OAUTH2_PROXY_TENANT_ID"

# CA_FILE_LIST_TEMPLATE
sed -i `
    -e ( @"
s|CLIENT_ID_TEMPLATE|$oauth2ProxyClientId|g;
s|CLIENT_SECRET_TEMPLATE|$oauth2ProxyClientSecret|g;
s|COOKIE_SECRET_TEMPLATE|$OAUTH2_PROXY_COOKIE_SECRET|g;
s|CA_FILE_LIST_TEMPLATE|$CA_FILE_LIST_TEMPLATE|g;
s|ALLOWED_GROUPS_TEMPLATE|$ALLOWED_GROUPS_TEMPLATE|g;
s|UPSTREAMS_TEMPLATE|$UPSTREAMS_TEMPLATE|g;
s|TENANT_TEMPLATE|$env:OAUTH2_PROXY_TENANT_ID|g;
"@ ) `
    "$projectRoot/data/oauth2-proxy.cfg"


docker build `
    -t "mcpws/oauth2-proxy:latest" `
    -f "$projectRoot/Dockerfile.azure" `
    "$projectRoot"
    
# revert the changes to the template file
git checkout -- "$projectRoot/data/oauth2-proxy.cfg"
rm -rf "$projectRoot/data/certs"

docker run -it --rm `
    --name oauth2-proxy `
    --network mcpws-local-dev-network `
    -e "http_proxy=$env:http_proxy" `
    -e "https_proxy=$env:https_proxy" `
    -e "no_proxy=$env:no_proxy" `
    -p 9882:443 `
    mcpws/oauth2-proxy:latest
    
