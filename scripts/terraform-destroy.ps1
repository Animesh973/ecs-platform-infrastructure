param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "prod")]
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

function Remove-SharedEcrRepositories {
    $projectLine = Get-Content "environments/shared.tfvars" |
        Where-Object { $_ -match '^\s*project_name\s*=' } |
        Select-Object -First 1
    if ($projectLine -notmatch '"([^"]+)"') {
        throw "Could not read project_name from environments/shared.tfvars."
    }

    $projectName = $Matches[1]
    foreach ($service in @("frontend", "backend")) {
        $repositoryName = "$projectName-$service"
        $description = & aws ecr describe-repositories --repository-names $repositoryName --output json 2>&1
        $describeExitCode = $LASTEXITCODE
        if ($describeExitCode -eq 0) {
            & aws ecr delete-repository --repository-name $repositoryName --force
            if ($LASTEXITCODE -ne 0) {
                throw "Failed to force-delete ECR repository '$repositoryName'."
            }
        } elseif (($description -join [System.Environment]::NewLine) -match 'RepositoryNotFoundException') {
            Write-Host "ECR repository $repositoryName is already absent."
        } else {
            throw "Could not inspect ECR repository '$repositoryName': $($description -join [System.Environment]::NewLine)"
        }
    }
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
    Write-Host "The S3 Terraform state bucket is retained."

    $otherEnvironment = if ($Environment -eq "dev") { "prod" } else { "dev" }
    New-EnvironmentDestroyPlan $Environment (Join-Path $planDirectory "$Environment.tfplan")

    $otherTerraformDirectory = "environments/$otherEnvironment"
    Invoke-Terraform $otherTerraformDirectory @("init", "-input=false")
    $otherStateOutput = & terraform "-chdir=$otherTerraformDirectory" state list 2>&1
    $otherStateExitCode = $LASTEXITCODE
    $otherStateText = $otherStateOutput -join [System.Environment]::NewLine
    if ($otherStateExitCode -ne 0) {
        if ($otherStateText -match 'No state file was found!') {
            Write-Host "$otherEnvironment has no Terraform state file; treating it as empty."
            $otherStateText = ""
        } else {
            throw "Could not safely read the $otherEnvironment Terraform state: $otherStateText"
        }
    }

    $destroyShared = [string]::IsNullOrWhiteSpace($otherStateText.Trim())
    if ($destroyShared) {
        Write-Host "No managed resources remain in $otherEnvironment; shared resources will also be destroyed."
        Write-Warning "This includes the VPC, ECR images, EFS filesystem, and uploaded PDFs."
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
    } else {
        Write-Host "$otherEnvironment still has Terraform-managed resources; shared resources will be retained."
    }

    $targetLabel = $Environment.ToUpperInvariant()
    if ($destroyShared) {
        $confirmation = "DELETE $targetLabel AND SHARED $accountId"
    } else {
        $confirmation = "DELETE $targetLabel $accountId"
    }
    $typedConfirmation = Read-Host "Type '$confirmation' to apply the destroy plan"
    if ($typedConfirmation -cne $confirmation) {
        throw "Confirmation did not match; no resources were destroyed."
    }

    Invoke-Terraform "environments/$Environment" @(
        "apply",
        "-input=false",
        (Join-Path $planDirectory "$Environment.tfplan")
    )
    if ($destroyShared) {
        Remove-SharedEcrRepositories
        Invoke-Terraform "." @("apply", "-input=false", (Join-Path $planDirectory "shared.tfplan"))
    }
} finally {
    Pop-Location
    if ($planDirectory -and (Test-Path -LiteralPath $planDirectory)) {
        Remove-Item -LiteralPath $planDirectory -Recurse -Force
    }
    $env:AWS_REGION = $previousAwsRegion
}
