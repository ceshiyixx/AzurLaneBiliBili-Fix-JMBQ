#!/bin/bash

# Download apkeep
get_artifact_download_url () {
    # Usage: get_download_url <repo_name> <artifact_name> <file_type>
    local api_url="https://api.github.com/repos/$1/releases/latest"
    local result=$(curl $api_url | jq ".assets[] | select(.name | contains(\"$2\") and contains(\"$3\") and (contains(\".sig\") | not)) | .browser_download_url")
    echo ${result:1:-1}
}

# Artifacts associative array aka dictionary
declare -A artifacts

artifacts["apkeep"]="EFForg/apkeep apkeep-x86_64-unknown-linux-gnu"
artifacts["apktool.jar"]="iBotPeaches/Apktool apktool .jar"

# Fetch all the dependencies
for artifact in "${!artifacts[@]}"; do
    if [ ! -f $artifact ]; then
        echo "Downloading $artifact"
        curl -L -o $artifact $(get_artifact_download_url ${artifacts[$artifact]})
    fi
done

chmod +x apkeep

# Download Azur Lane
echo "Get Azur Lane apk"
7z x com.bilibili.AzurLane.zip
echo "apk downloaded !"

echo "Decompile Azur Lane apk"
# 修改1：去掉了 -q 参数，并把 -f 放到了 d 后面
java -jar apktool.jar d -f com.bilibili.AzurLane.apk

echo "Copy JMBQ libs"
mkdir -p com.bilibili.AzurLane/lib
# 直接使用当前目录下你上传的最新源码，不再去 git clone 旧版
cp -r src AL_Mod_Maker com.bilibili.AzurLane/lib/

echo "Patching Azur Lane with JMBQ"
oncreate=$(grep -n -m 1 'onCreate'  com.bilibili.AzurLane/smali_classes3/com/unity3d/player/UnityPlayerActivity.smali | sed  's/[0-9]*\:\(.*\)/\1/')
sed -ir "N; s#\($oncreate\n    .locals 2\)#\1\n    const-string v0, \"JMBQ\"\n\n    invoke-static {v0}, Ljava/lang/System;->loadLibrary(Ljava/lang/String;)V\n#" com.bilibili.AzurLane/smali_classes3/com/unity3d/player/UnityPlayerActivity.smali

echo "Build Patched Azur Lane apk"
# 修改2：去掉了 -q 参数，并把 -f 放到了 b 后面
mkdir -p build
java -jar apktool.jar b -f com.bilibili.AzurLane -o build/com.bilibili.AzurLane.patched.apk

echo "Set Github Release version"
s=($(./apkeep -a com.bilibili.AzurLane -l .))
echo "PERSEUS_VERSION=$(echo ${s[-1]})" >> $GITHUB_ENV
