# VolumetricLighting

## Overview
Project was created as a Bachelors thesis, presenting simulation of volumetric lighting with OpenGL 4.5. Additionally there is an implementation of the
GLTF format file for importing of the scene, PBR shading for more realistic outcome. 

## Used tools

- Visual Studio 2022 (now it uses 2026 version)
- AssetKit 0.2.0 (now uses v0.3.2)
- Imgui v1.90
- stb library - 
- glm math library v1.0.3
- glew library v2.3.1
- glfw library v3.5.1

## Installation

For ground up installation use `build.ps1`.

### Build tools

1. Install : \[Build Tools for Visual Studio](https://visualstudio.microsoft.com/downloads/)
    1. Open Visual Studio Installer
    2. Launch Visual Studio Build Tools
    3. In command prompt check for msbuild --help to verify that you see msbuild tool
2. Choose : Desktop develpment with C++
3. Uncheck everything apart from MSVC build tools and Windows SDK (GL/glu.h) (\~6GB)
4. Add msbuild tool to the path : `$env:Path += ';[path]'`

Example:
```
$env:Path += ';C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\MSBuild\Current\Bin'
```

5. Compilation on Windows (`build.ps1`)

    If you are compiling on Windows, there is a script that should build whole project and test by running application 


## Running

Before running .exe file located in the bin folder after successful build please add lib folder to your paths.

Example:
```
 $env:Path += ';C:\Users\Wolfee\Desktop\VolumetricLighting\lib'
```

## Others 

#### Notes

##### 1. Check for linking problem: 
dumpbin /linkermember:2 libcmt.lib | findstr /i printf


##### 2. Linking problem was due to the : 
a. using static insted of dynamic - __impl - means that its dynamic
b. using 32 bits instead of 64 - between impl and name of the function when its 32 there are double underscore.

##### 3. Test run with cmake for assetkit:
```
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_ASM_COMPILER='C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\MSBuild\Current\Bin\MSBuild.exe'
```