param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "prod", "all")]
    [string]$Environment
)

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$planDirectory = $null
$previousAwsRegion = $env:AWS_REGION

function Invoke-Terraform {
    param(
        [Parameter(Mandatory = $true)]
        [string]$WorkingDirectory,
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    & terraform "-chdir=$WorkingDirectory" @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform failed in '$WorkingDirectory' with exit code $LASTEXITCODE."
    }
}

function New-EnvironmentDestroyPlan {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Target,
        [Parameter(Mandatory = $true)]
        [string]$PlanPath
    )

    $terraformDirectory = "environments/$Target"
    Invoke-Terraform $terraformDirectory @("init", "-input=false")
    Invoke-Terraform $terraformDirectory @("validate")
    Invoke-Terraform $terraformDirectory @(
        "plan",
        "-destroy",
        "-input=false",
        "-no-color",
        "-var-file=../$Target.tfvars",
        "-out=$PlanPath"
    )
    Invoke-Terraform $terraformDirectory @("show", "-no-color", $PlanPath)
}

Push-Location $repoRoot
try {
    $sharedConfig = Get-Content "environments/shared.tfvars"
    $regionLine = $sharedConfig | Where-Object { $_ -match '^\s*aws_region\s*=' } | Select-Object -First 1
    $configuredRegion = $null
    if ($regionLine -match '"([^"]+)"') {
        $configuredRegion = $Matches[1]
    }
    if ([string]::IsNullOrWhiteSpace($env:AWS_REGION)) {
        $env:AWS_REGION = $configuredRegion
    }
    if ([string]::IsNullOrWhiteSpace($env:AWS_REGION)) {
        throw "Set AWS_REGION or define aws_region in environments/shared.tfvars."
    }

    $accountId = (& aws sts get-caller-identity --query Account --output text).Trim()
    if ($LASTEXITCODE -ne 0 -or $accountId -notmatch '^\d{12}$') {
        throw "Could not determine the 12-digit AWS account ID."
    }

    $planDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "veridox-destroy-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $planDirectory | Out-Null

    Write-Host "AWS account: $accountId"
    Write-Host "AWS region:  $env:AWS_REGION"
    Write-Host "Destroy target: $Environment"
    if ($Environment -eq "all") {
        Write-Warning "This removes DEV, PROD, shared infrastructure, ECR images, and EFS uploaded PDFs."
        Write-Host "The S3 Terraform state bucket is retained."
    }

    if ($Environment -in @("dev", "all")) {
        New-EnvironmentDestroyPlan "dev" (Join-Path $planDirectory "dev.tfplan")
    }
    if ($Environment -in @("prod", "all")) {
        New-EnvironmentDestroyPlan "prod" (Join-Path $planDirectory "prod.tfplan")
    }
    if ($Environment -eq "all") {
        Invoke-Terraform "." @("init", "-input=false")
        Invoke-Terraform "." @("validate")
        Invoke-Terraform "." @(
            "plan",
            "-destroy",
            "-input=false",
            "-no-color",
            "-var-file=environments/shared.tfvars",
            "-var=force_delete_ecr_images=true",
            "-out=$(Join-Path $planDirectory 'shared.tfplan')"
        )
        Invoke-Terraform "." @("show", "-no-color", (Join-Path $planDirectory "shared.tfplan"))
    }

    switch ($Environment) {
        "dev" { $confirmation = "DELETE DEV $accountId" }
        "prod" { $confirmation = "DELETE PROD $accountId" }
        "all" { $confirmation = "DELETE ALL $accountId" }
    }
    $typedConfirmation = Read-Host "Type '$confirmation' to apply the destroy plan"
    if ($typedConfirmation -cne $confirmation) {
        throw "Confirmation did not match; no resources were destroyed."
    }

    if ($Environment -eq "dev") {
        Invoke-Terraform "environments/dev" @("apply", "-input=false", (Join-Path $planDirectory "dev.tfplan"))
    } elseif ($Environment -eq "prod") {
        Invoke-Terraform "environments/prod" @("apply", "-input=false", (Join-Path $planDirectory "prod.tfplan"))
    } else {
        Invoke-Terraform "environments/dev" @("apply", "-input=false", (Join-Path $planDirectory "dev.tfplan"))
        Invoke-Terraform "environments/prod" @("apply", "-input=false", (Join-Path $planDirectory "prod.tfplan"))
        Invoke-Terraform "." @("apply", "-input=false", (Join-Path $planDirectory "shared.tfplan"))
    }
} finally {
    Pop-Location
    if ($planDirectory -and (Test-Path -LiteralPath $planDirectory)) {
        Remove-Item -LiteralPath $planDirectory -Recurse -Force
    }
    $env:AWS_REGION = $previousAwsRegion
}
