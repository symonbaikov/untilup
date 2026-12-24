#!/usr/bin/env bash
# Fails when the app's code reaches for the network, the microphone, the photos, or a way to keep
# pictures from the camera. It reads the code by words, so it is a guard and no proof.
#  usage: tools/check-privacy.sh
set -uo pipefail
cd "$(dirname "$0")/../ios" || exit 1
folders=(App Intents Shared AlarmUI Core/Sources)
for f in "${folders[@]}"; do [ -d "$f" ] || { echo "privacy: $f is gone, nothing was checked"; exit 1; }; done
network='URLSession|NSURLConnection|URLRequest|import (Network|WebKit|SafariServices|CloudKit|MultipeerConnectivity)|NWConnection|CFSocket|CFStream|getaddrinfo'
keeping='AVCaptureMovieFileOutput|AVCapturePhotoOutput|AVAssetWriter|AVAudioRecorder|AVAudioEngine|AVCaptureAudio|for: \.audio|import Photos|UIImageWriteToSavedPhotosAlbum|pngData|jpegData|CGImageDestination'
# MedalShots draws the pictures of the medals on a Mac. It is not in the app.
if found="$(grep -rnE "$network|$keeping" "${folders[@]}" --include='*.swift' | grep -v '^Core/Sources/MedalShots/')"; then
  echo "privacy: this does not belong in the app"; echo "$found"; exit 1
fi
if ! grep -q 'path: Core' project.yml || [ "$(grep -c '\.package(url:' Core/Package.swift)" != 1 ]; then
  echo "privacy: a new package. Look at what it does, then change this check"; exit 1
fi
echo "privacy: no network, no microphone, nothing kept from the camera"
