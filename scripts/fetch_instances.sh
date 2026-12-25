#!/usr/bin/env bash
set -euo pipefail

# Derived from https://github.com/thunder-app/thunder/blob/develop/.github/workflows/instances.yml

function paged() {
    software=$1
    # fill hardcoded domains to include with empty list as default
    domains="${2:-}"

    url="https://api.fedidb.org/v1/servers?software=${software}&limit=40"

    while true
    do
        data=$(curl -X GET $url 2> /dev/null)
        domains="${domains}"$'\n'"$(echo "$data" | jq -r '.data[].domain')"
        url=$(echo "$data" | jq -r '.links.next // empty')

        if [ -z $url ]; then
            break
        fi
    done
    echo "$domains" | sort -u > "${software}_instances.txt"
}
function dataset() {
    software=$1
    # fill hardcoded domains to include with empty list as default
    domains="${2:-}"
    url=https://api.fedidb.org/datasets/server-domains/${software}.txt.gz
    domains+=$(wget -O - $url | gunzip)
    echo "$domains" | sort -u > ${software}_instances.txt
}

paged 'mbin' 'fedia.io'
dataset 'lemmy'
dataset 'piefed'
dataset 'mastodon'

cat lemmy_instances.txt piefed_instances.txt mbin_instances.txt mastodon_instances.txt | sort -u > instances.txt

cat << EOF > lib/src/utils/instances.dart
import 'package:interstellar/src/controller/server.dart';

const Map<String, ServerSoftware> knownInstances = {
$(awk '{ print "  \047"$0"\047: ServerSoftware.mbin," }' mbin_instances.txt)

$(awk '{ print "  \047"$0"\047: ServerSoftware.piefed," }' piefed_instances.txt)

$(awk '{ print "  \047"$0"\047: ServerSoftware.lemmy," }' lemmy_instances.txt)

$(awk '{ print "  \047"$0"\047: ServerSoftware.mbin," }' mastodon_instances.txt)
};
EOF

# Put the instances in the Android manifest file
manifestInstances="$(awk '{ print "                <data android:host=\""$0"\" />" }' instances.txt)"
inSection=false
while IFS= read -r line; do
    if [[ $line == *"#AUTO_GEN_INSTANCE_LIST_DO_NOT_TOUCH#"* ]]; then
      inSection=true
    fi

    if [[ $line == *"#INSTANCE_LIST_END#"* ]]; then
      echo "$manifestInstances" >> android/app/src/main/AndroidManifest-new.xml
      inSection=false
    fi

    if [[ $line == *"android:host"* ]]; then
      if [ "$inSection" = true ]; then
        continue
      fi
    fi

    echo "$line" >> android/app/src/main/AndroidManifest-new.xml
done < android/app/src/main/AndroidManifest.xml
mv android/app/src/main/AndroidManifest-new.xml android/app/src/main/AndroidManifest.xml

rm instances.txt lemmy_instances.txt piefed_instances.txt mbin_instances.txt mastodon_instances.txt
