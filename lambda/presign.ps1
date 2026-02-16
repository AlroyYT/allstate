$Bucket = "alroy-log-platform-2026"
$Prefix = "logs/"

Write-Host "Searching for latest log in s3://$Bucket/$Prefix ..."

# Function to get latest file
function Get-LatestLog {
    $latest = aws s3api list-objects-v2 `
      --bucket $Bucket `
      --prefix $Prefix `
      --query "sort_by(Contents, &LastModified)[-1].Key" `
      --output text
    
    return $latest
}

# Get latest with retry (in case of immediate execution)
$latest = Get-LatestLog

if ($latest -eq "None" -or [string]::IsNullOrWhiteSpace($latest)) {
    Write-Host "No logs found yet. Waiting 3 seconds for Vector to upload..."
    Start-Sleep -Seconds 3
    $latest = Get-LatestLog
}

if ($latest -eq "None" -or [string]::IsNullOrWhiteSpace($latest)) {
    Write-Host "ERROR: No logs found in s3://$Bucket/$Prefix"
    Write-Host "TIP: Make sure Vector is running and has processed logs."
    exit 1
}

Write-Host "SUCCESS: Found log file."
Write-Host "File: $latest"

# Get file timestamp
$lastModified = aws s3api head-object `
  --bucket $Bucket `
  --key $latest `
  --query "LastModified" `
  --output text

Write-Host "Last Modified: $lastModified"

# Generate presigned URL (valid for 7 days)
$url = aws s3 presign "s3://$Bucket/$latest" --expires-in 604800

Write-Host ""
Write-Host "--- Pre-signed URL (Valid 7 Days) ---"
Write-Host $url
Write-Host ""
Write-Host "TIP: Click the URL to download or view in browser"