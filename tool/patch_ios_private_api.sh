#!/usr/bin/env bash
set -eu

hosted_cache="${PUB_CACHE:-$HOME/.pub-cache}/hosted/pub.dev"
webrtc_ios=ios/Classes/FlutterRTCDesktopCapturer.m
webrtc_darwin=common/darwin/Classes/FlutterRTCDesktopCapturer.m
webrtc_macos=macos/Classes/FlutterRTCDesktopCapturer.m
livekit_ios=ios/Classes/BroadcastManager.swift

for package in "$hosted_cache"/flutter_webrtc-* "$hosted_cache"/livekit_client-*; do
    case "${package##*/}" in
        flutter_webrtc-*) set -- "$@" "$package/$webrtc_ios" "$package/$webrtc_darwin" "$package/$webrtc_macos" ;;
        livekit_client-*) set -- "$@" "$package/$livekit_ios" ;;
    esac
done

for source in "$@"; do
    if [ ! -f "$source" ] || [ ! -r "$source" ]; then
        printf 'Required dependency file missing or unreadable: %s\n' "$source" >&2
        exit 1
    fi
done

patched=$(mktemp "${TMPDIR:-/tmp}/patch-ios-private-api.XXXXXX")
trap 'rm -f "$patched"' EXIT

for source in "$@"; do
    # Match the entire invocation before dropping any of its lines.
    if ! awk '
        function is_line(expected, actual) {
            if ((getline actual) != 1) return 0
            sub(/^[[:space:]]+/, "", actual)
            sub(/[[:space:]]+$/, "", actual)
            return actual == expected
        }
        /^[[:space:]]*SEL selector = NSSelectorFromString\(@"buttonPressed:"\);[[:space:]]*$/ {
            if (!is_line("if ([picker respondsToSelector:selector]) {") ||
                !is_line("[picker performSelector:selector withObject:nil];") ||
                !is_line("}")) exit 1
            next
        }
        /^[[:space:]]*let selector = NSSelectorFromString\("buttonPressed:"\)[[:space:]]*$/ {
            if (!is_line("guard view.responds(to: selector) else { return }") ||
                !is_line("view.perform(selector, with: nil)")) exit 1
            next
        }
        { print }
    ' "$source" > "$patched"; then
        printf 'Could not patch the expected selector block in %s\n' "$source" >&2
        exit 1
    fi

    if ! cmp -s "$source" "$patched"; then
        cat "$patched" > "$source"
        printf 'Patched %s\n' "$source"
    fi
done

if grep -rnF -- 'buttonPressed' "$hosted_cache"/flutter_webrtc-* "$hosted_cache"/livekit_client-*; then
    printf 'Private selector references remain in the iOS dependencies.\n' >&2
    exit 1
else
    grep_status=$?
    if [ "$grep_status" -ne 1 ]; then
        printf 'Could not verify the iOS dependencies (grep exit %s).\n' "$grep_status" >&2
        exit 1
    fi
    printf 'grep: no buttonPressed matches (exit 1).\n'
fi
