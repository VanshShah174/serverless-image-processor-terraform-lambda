# PowerShell script to build Lambda layer with Docker
Write-Host "🚀 Building Lambda Layer with Pillow using Docker..." -ForegroundColor Green

# Get script and project directories
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $ScriptDir
$TerraformDir = Join-Path $ProjectDir "terraform"

# Create terraform directory if it doesn't exist
if (!(Test-Path $TerraformDir)) {
    New-Item -ItemType Directory -Path $TerraformDir -Force | Out-Null
    Write-Host "📁 Created terraform directory: $TerraformDir" -ForegroundColor Yellow
}

# Check if Docker is installed and running
try {
    docker info | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not installed or not running" -ForegroundColor Red
    Write-Host "📖 Please install Docker Desktop from: https://www.docker.com/products/docker-desktop" -ForegroundColor Yellow
    exit 1
}

Write-Host "📦 Building layer in Linux container (Python 3.12)..." -ForegroundColor Cyan
Write-Host "📍 Output directory: $TerraformDir" -ForegroundColor Gray

# Build the layer using Docker
Write-Host "🔧 Running Docker container..." -ForegroundColor Cyan

$dockerCommand = @"
docker run --rm --platform linux/amd64 -v "${TerraformDir}:/output" python:3.12-slim bash -c "
echo '📦 Installing Pillow for Linux AMD64...' && 
pip install --quiet Pillow==10.4.0 -t /tmp/python/lib/python3.12/site-packages/ && 
cd /tmp && 
echo '📦 Creating layer zip file...' && 
apt-get update -qq && apt-get install -y -qq zip > /dev/null 2>&1 && 
zip -q -r pillow_layer.zip python/ && 
echo '🔍 Checking output directory...' && 
ls -la /output/ && 
echo '📦 Copying layer file...' && 
cp pillow_layer.zip /output/pillow_layer.zip && 
echo '✅ Layer built successfully for Linux (Lambda-compatible)!'
"
"@

try {
    Invoke-Expression $dockerCommand
    
    # Check if the layer was created successfully
    $LayerPath = Join-Path $TerraformDir "pillow_layer.zip"
    if (Test-Path $LayerPath) {
        Write-Host "📍 Location: $LayerPath" -ForegroundColor Green
        Write-Host "✅ Layer is now compatible with AWS Lambda on all platforms!" -ForegroundColor Green
        
        # Show file size
        $FileSize = (Get-Item $LayerPath).Length
        Write-Host "📊 Layer size: $([math]::Round($FileSize/1MB, 2)) MB" -ForegroundColor Cyan
    } else {
        Write-Host "❌ Failed to create layer zip file" -ForegroundColor Red
        Write-Host "🔍 Contents of terraform directory:" -ForegroundColor Yellow
        Get-ChildItem $TerraformDir | Format-Table Name, Length, LastWriteTime
        exit 1
    }
} catch {
    Write-Host "❌ Docker command failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}