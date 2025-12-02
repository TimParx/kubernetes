# Gathers container image versions from Deployments, StatefulSets, and DaemonSets across all namespaces.
# Maciej Smolinski
# version 1.0
# Date: 2025-11-22

# Define output report path
# $ReportPath = Join-Path -Path $env:TEMP -ChildPath "K8s_Reports"
$ReportPath = Join-Path -Path C:\temp -ChildPath "K8s_Reports"

# Ensure the report directory exists
if (-not (Test-Path -Path $ReportPath)) {
    Write-Host "Creating report directory in TEMP: $ReportPath"
    New-Item -Path $ReportPath -ItemType Directory | Out-Null
}

# Define the file name with timestamp
$OutputFileName = "K8s_Image_Versions_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"

# Define the full path for the output file
$FullOutputPath = Join-Path -Path $ReportPath -ChildPath $OutputFileName
$Results = @() # Array to hold all processed objects (final report)

# ---  ---
Function Process-K8sResources {
    param(

        # Name used in 'kubectl get' (e.g., "deployments")
        [Parameter(Mandatory=$true)]
        [string]$ResourceNamePlural
    )

    Write-Host "Fetching data for ($($ResourceNamePlural))..."

    # Use try-catch for error handling (e.g., if 'kubectl' fails or no permissions)
    try {
        # Fetch JSON data from Kubernetes and convert it into PowerShell objects
        $Resources = kubectl get $ResourceNamePlural --all-namespaces -o json | ConvertFrom-Json
    }
    catch {
        Write-Warning "WARNING: Failed to fetch $($ResourceNamePlural) resources. Error: $($_.Exception.Message)"
        return
    }

    # Iterate through each resource item (e.g., one specific Deployment)
    foreach ($item in $Resources.items) {
        $ResourceKind = $item.kind
        $namespace = $item.metadata.namespace
        $name = $item.metadata.name
        
        # Iterate through all containers defined in the Pod template specification
        foreach ($container in $item.spec.template.spec.containers) {
            # Add a structured custom object (row) to the global results array
            # $script:Results to ensure to modify the variable defined outside the function
            $script:Results += [PSCustomObject]@{
                'ResourceKind'  = $ResourceKind;
                'Namespace'     = $namespace;
                'ResourceName'  = $name;
                'ContainerName' = $container.name;
                'Image'         = $container.image
            }
        }
    }
}

# --- EXECUTION ---
Process-K8sResources -ResourceNamePlural "deployments"
Process-K8sResources -ResourceNamePlural "statefulsets"
Process-K8sResources -ResourceNamePlural "daemonsets"

# --- EXPORT ---
if ($Results.Count -gt 0) {
    Write-Host "Saving results to file: $($OutputFileName)"
    # Export the collected objects to a CSV file
    $Results | Export-Csv -Path $FullOutputPath -NoTypeInformation
    Write-Host "Done. File $($OutputFileName) created with $($Results.Count) entries."
}
else {
    Write-Warning "No container entries found for export. Check your cluster connection and permissions."
}