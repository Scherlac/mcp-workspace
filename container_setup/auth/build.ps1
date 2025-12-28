#!/usr/bin/env pwsh

# Make sure you are logged in to azure and/or trusted registry using the following commands:
#az login --use-device-code
#az acr login -n arcname
#docker login
param(
    $buildStage="dev",
    $gitHash=$(git rev-parse --short=7 HEAD),
    $dockerRegistry="loacalhost",
    $dockerOrganization="mcpws",
    $pipenvIndexUrl,
    $lastParam
)

$startLocation=$PWD
$containerPath=$PSScriptRoot
$workSpace="$containerPath/../.."
$dockerPath="$containerPath/Dockerfile.azure"

switch -wildcard ($buildStage) {
    "dev*" {
        $hostName = $hostNameFormat -f "-d"
        $baseTag = "dev"
      }
    "stage*" {
        $hostName = $hostNameFormat -f "-q"
        $baseTag="stage"
      }
    "prod*" {
        $hostName = $hostNameFormat -f "-"
        $baseTag="prod"
      }
}

$dockerVersionTag="${baseTag}-${gitHash}"
$dockerVersionTagLatest="${baseTag}-latest"

Get-Date

# ******************* base *******************

$dockerRepository="oauth2-proxy"
echo "Building the image for repository ${dockerRepository} with tag ${dockerVersionTag} and ${dockerVersionTagLatest}"

# docker pull "${dockerRegistry}/${dockerOrganization}/${dockerRepository}:${dockerVersionTagLatest}"

echo "INFO: $dockerRepository $dockerPath $workSpace"

$ret = $true
#    --progress=plain `

docker build `
      --build-arg IMAGE_VERSION=$dockerVersionTagLatest `
      --build-arg PIPENV_PYPI_MIRROR=$pipenvIndexUrl `
      --build-arg RELEASE_STAGE=$baseTag `
      -t "${dockerRegistry}/${dockerOrganization}/${dockerRepository}:${dockerVersionTag}" `
      -t "${dockerRegistry}/${dockerOrganization}/${dockerRepository}:${dockerVersionTagLatest}" `
      -f $dockerPath $workSpace
$ret = $ret -and $?

#docker push "${dockerRegistry}/${dockerOrganization}/${dockerRepository}:${dockerVersionTag}"
docker push "${dockerRegistry}/${dockerOrganization}/${dockerRepository}:${dockerVersionTagLatest}"
$ret = $ret -and $?

if (-not $ret) {
    # we fail in case the docker commands have filed 
    exit 1
}
