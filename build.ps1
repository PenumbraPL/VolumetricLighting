# Building script for Windows
# =========================
# 
# TODO: Testing a lot of scenerions, variable paths.
# TODO: Test building for debug with debug symbols, as well as 32bit and 64bit builds.
# TODO: Later translate to cmake script for cross-platform building.
#

function Invoke-Build {
    [CmdletBinding()]
    param()
    
    if ($PSCmdlet.ShouldContinue("Are you sure that all required tools are installed?", "Confirm Build")) {
        Write-Host "Building..."
    } else {
        Write-Host "Skipped build."
        exit 1
    }
}

function Confirm-Delete {
    [CmdletBinding()]
    param()
    
    if ($PSCmdlet.ShouldContinue("Do you want to delete the build files?", "Confirm Delete")) {
        Write-Host "Deleting build files..."
        return $true
    } else {
        Write-Host "Skipped deletion."
        return $false
    }
}

Write-Host -ForegroundColor Yellow @"
This is a script to build the project on Windows.
Before you start make sure that the following tools are available on your system:
- Build tools for Visual Studio - Microsoft SDK + MSVC compiler :  $((Get-Command msbuild -ErrorAction SilentlyContinue).Source)
- CMake (Linux only): $((Get-Command cmake -ErrorAction SilentlyContinue).Source)
- Git:  $((Get-Command git -ErrorAction SilentlyContinue).Source)
"@


Invoke-Build

Write-Output "Checking if git submodules are initialized and updated..."
Invoke-Expression "git submodule update --init --recursive"

Write-Output "Downloading and extracting GLFW and GLEW libraries..."
$projectRoot = $PSScriptRoot
$buildDir = Join-Path -Path $projectRoot -ChildPath "build"
New-Item -ItemType Directory -Path $buildDir -Force | Out-Null

$glfwUrl = "https://github.com/glfw/glfw/releases/download/3.5.1/glfw-3.5.1.bin.WIN64.zip"
$glewUrl = "https://github.com/nigels-com/glew/releases/download/glew-2.3.1/glew-2.3.1-win32.zip"
$assetsUrl = "https://github.com/PenumbraPL/VolumetricLighting/releases/download/v1.0/resources.zip"

$glfwZip = Join-Path $buildDir "glfw-3.5.1.bin.WIN64.zip"
$glewZip = Join-Path $buildDir "glew-2.3.1-win32.zip"
$assetsZip = Join-Path $buildDir "res.zip"

if (-not (Test-Path $buildDir/glfw -PathType Container)) {
    Invoke-WebRequest -Uri $glfwUrl -OutFile $glfwZip
    Expand-Archive -Path $glfwZip -DestinationPath $buildDir/glfw -Force
}

if (-not (Test-Path $buildDir/glew -PathType Container)) {
    Invoke-WebRequest -Uri $glewUrl -OutFile $glewZip
    Expand-Archive -Path $glewZip -DestinationPath $buildDir/glew -Force
}

Write-Output "Downloading and extracting assetkit..."
if (Test-Path -Path $buildDir/assetkit -PathType Container) {
    Write-Output "Folder exists: $buildDir/assetkit"
    Write-Output "Skipping cloning ...."
} else {
    git clone --recursive https://github.com/recp/assetkit.git build/assetkit --branch v0.3.1 --single-branch
}

Write-Output "Downloading and extracting assets..."
if (-not (Test-Path $projectRoot/res -PathType Container)) {
    Invoke-WebRequest -Uri $assetsUrl -OutFile $assetsZip
    Expand-Archive -Path $assetsZip -DestinationPath $projectRoot -Force
}

# Change proj from v143 to v145
$dsBuildDir = Join-Path -Path $buildDir -ChildPath "assetkit/deps/ds/win"
$assetkitBuildDir = Join-Path -Path $buildDir -ChildPath "assetkit/win"
$assetkitProj = "assetkit.vcxproj"
$dsProj = "libds.vcxproj"

Write-Output "Changing VS project version from v142 to v145 in $dsBuildDir/$dsProj"
(Get-Content -Path $dsBuildDir/$dsProj -Raw) -replace 'v142', 'v145' |
    Set-Content -Path $dsBuildDir/$dsProj -NoNewline

Write-Output "Changing VS project version from v142 to v145 in $assetkitBuildDir/$assetkitProj"
(Get-Content -Path $assetkitBuildDir/$assetkitProj -Raw) -replace 'v142', 'v145' |
    Set-Content -Path $assetkitBuildDir/$assetkitProj -NoNewline


# default path
$searchRoot = "C:\Program Files (x86)\Microsoft Visual Studio"
if (Test-Path $searchRoot -PathType Container) {
    $found = Get-ChildItem -Path $searchRoot -Filter "MSBuild.exe" -Recurse -ErrorAction SilentlyContinue
    $found | Select-Object -ExpandProperty FullName
    $msbuildPath = $found | Select-Object -First 1 -ExpandProperty FullName
    Write-Output "Using MSBuild.exe from the location: $msbuildPath"
    $env:Path += ";$($msbuildPath | Split-Path -Parent)"
}

# Wrong configuration in build files for assetkit and ds in version 3.1 (3.2 named somewhere)
(Get-Content -Path $assetkitBuildDir/build.bat -Raw) -replace 'git submodule -q update --init --recursive 2> \$null', "git submodule -q update --init --recursive" |
    Set-Content -Path $assetkitBuildDir/build.bat -NoNewline

(Get-Content -Path $assetkitBuildDir/build.bat -Raw) -replace 'msbuild assetkit.vcxproj /p:Configuration=Debug', "msbuild $assetkitBuildDir/$assetkitProj /p:Configuration=Release  /p:Platform=x64" |
    Set-Content -Path $assetkitBuildDir/build.bat -NoNewline

(Get-Content -Path $dsBuildDir/build.bat -Raw) -replace 'msbuild libds.vcxproj /p:Configuration=Release', "msbuild $dsBuildDir/$dsProj /p:Configuration=Release  /p:Platform=x64" |
    Set-Content -Path $dsBuildDir/build.bat -NoNewline

Write-Output "Running build ...."
Invoke-Expression "$assetkitBuildDir/build.bat"
Write-Output "Build completed ...."

if (-not (Test-Path $projectRoot/lib -PathType Container)){
    Write-Output "Creating lib folder ...."
    New-Item -ItemType Directory -Path $projectRoot/lib | Out-Null
}

if (-not (Test-Path $projectRoot/include -PathType Container)){
    Write-Output "Creating include folder ...."
    New-Item -ItemType Directory -Path $projectRoot/include  | Out-Null
}

Write-Output "Copying build artifacts ...."
Copy-Item -Path "$assetkitBuildDir/x64/Release/*" -Destination "$projectRoot/lib/" -Include "*.dll", "*.lib" -Verbose
Copy-Item -Path "$dsBuildDir/x64/Release/*" -Destination "$projectRoot/lib/" -Include "*.dll", "*.lib" -Verbose                    # TODO: copy too much from here
Copy-Item -Path "$buildDir/glew/glew-2.3.1/lib/Release/x64/*" -Destination "$projectRoot/lib/" -Include "*.dll", "*.lib" -Verbose
Copy-Item -Path "$buildDir/glew/glew-2.3.1/bin/Release/x64/*" -Destination "$projectRoot/lib/" -Include "*.dll", "*.lib" -Verbose
Copy-Item -Path "$buildDir/glfw/glfw-3.5.1.bin.WIN64/lib-vc2026/*" -Destination "$projectRoot/lib/" -Include "*.dll", "*.lib" -Verbose


Write-Output "Copying includes ...."
New-Item -ItemType Directory -Path $projectRoot/include/ak -Force | Out-Null
Copy-Item -Path "$buildDir/assetkit/include/ak/*" -Destination "$projectRoot/include/ak" -Include "*.h", "*.hpp" -Verbose
New-Item -ItemType Directory -Path $projectRoot/include/ds -Force | Out-Null
Copy-Item -Path "$buildDir/assetkit/deps/ds/include/ds/*" -Destination "$projectRoot/include/ds" -Include "*.h", "*.hpp" -Verbose
New-Item -ItemType Directory -Path $projectRoot/include/GL -Force | Out-Null
Copy-Item -Path "$buildDir/glew/glew-2.3.1/include/GL/*" -Destination "$projectRoot/include/GL" -Include "*.h", "*.hpp" -Verbose
New-Item -ItemType Directory -Path $projectRoot/include/GLFW -Force | Out-Null
Copy-Item -Path "$buildDir/glfw/glfw-3.5.1.bin.WIN64/include/GLFW/*" -Destination "$projectRoot/include/GLFW" -Include "*.h", "*.hpp" -Verbose


Write-Output "Building solution ...."
msbuild $projectRoot\VolumetricLighting.sln -t:Rebuild -p:Configuration=Release -p:Platform=x64
Write-Output "Build completed ...."

Write-Host -ForegroundColor Yellow "Do you want to delete the build files?"
if(Confirm-Delete) {
    Write-Output "Cleaning up build directory ...."
    Remove-Item -Path $buildDir -Recurse -Force
}


Write-Output "Test execution ...."
$env:Path += ";$projectRoot/lib"
Invoke-Expression "$projectRoot/bin/VolumetricLighting.exe"
Write-Output "Script completed ...."