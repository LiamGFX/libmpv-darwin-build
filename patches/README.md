# Patches

Applied in `nix/packages/mk-pkg-*/default.nix`. On an upgrade: change the pins
in `packages.lock.nix`, run `git apply --check` for each patch below against
the new source, and re-port only the ones that fail.

Pinned: mpv 0.42.0, FFmpeg 9.1, libplacebo 7.387.0.

## mpv

| Patch | Origin | Purpose | Drop when |
|---|---|---|---|
| `mpv-sv-pcm-tap.patch` | SuperViewer | Copies the final post-filter PCM (after HRIR) for the visualizer; new file `audio/out/sv_pcm_tap.c`, one hook in `ao_post_process_data()`. From sv13 also two lines in `buffer.c` (`ao_read_data_locked`) passing the chunk's speaker time, so `sv_pcm_tap_playing()` / `sv_pcm_tap_read_until()` keep the visualizer in step with what is heard. | Never (ours). |
| `mpv-sv-ios-avfoundation.patch` | SuperViewer | Lets the AVFoundation audio output build for iOS and tvOS: CoreAudio HAL code limited to macOS (`SV_CA_HAL`), an empty device list there, the macOS-only device UID skipped, `osdep/utils-mac.c` built. Needed since sv13 enables `-Davfoundation` for iPhone multichannel Spatial Audio. | When upstream mpv guards the HAL by platform. |
| `mpv-audiounit-shared-session.patch` | Inherited (fork) | Reference-counts the iOS AVAudioSession so one player's uninit doesn't silence another; adds `--audiounit-skip-session-management`. | Upstream stops deactivating the session in `uninit`. |
| `mpv-sv-avsbuf.patch` | SuperViewer | `--vo=avsbuf`: AVSampleBufferDisplayLayer video output for iOS/tvOS (PiP, background, 10-bit/HDR). New file `video/out/vo_avsbuf.m`, one `vo.c` entry, one meson option and block. From sv16: Match Content set in reconfig and the start held for the TV's mode switch, Dolby Vision frames ask for Dolby Vision mode, refresh-aligned frame stamps on Apple TV, Dolby Vision frames tagged BT.2020. | Never (ours). |
| `mpv-fix-missing-objc.patch` | Inherited (fork) | Adds the objc language where `.m` sources are added; 0.41.0 only does it when it detects a macOS SDK. | Upstream adds objc for iOS cross builds. |
| `mpv-fix-view-metal-layer.patch` | Upstream (mpv f32e7ef, 7f505de) | `View.isOpaque` casts to `CAMetalLayer`, so libmpv builds without Vulkan compile (0.42.0 referenced `MetalLayer`, which only exists with Vulkan), and returns the layer's `isOpaque` uninverted. | mpv 0.42.1 or newer. |

## FFmpeg

| Patch | Origin | Purpose | Drop when |
|---|---|---|---|
| `ffmpeg-sv-videotoolbox-dovi-p5.patch` | SuperViewer | Dolby Vision profile 5 on iPhone and Apple TV: VideoToolbox session made for `dvh1` with the stream's dvcC record, and each frame's RPU passed back in after its slices (VLC's approach), so the picture is reshaped to BT.2020 PQ instead of showing green and purple. Only `libavcodec/videotoolbox.c`; macOS and other profiles unchanged. From sv16. | FFmpeg's VideoToolbox hwaccel handles Dolby Vision itself. |

## Other

| Patch | Origin | Purpose | Drop when |
|---|---|---|---|
| `ltmain-target-passthrough.patch` | Inherited (fork) | libtool target flags pass-through (libass build). | Unchanged by this upgrade. |

## Removed with the mpv 0.41.0 / FFmpeg 8.0.3 move (Nov 2026)

- `ffmpeg-fix-hls-mp4-seek.patch`: fixed upstream (`hls_read_seek` resets `cur_init_section`).
- `ffmpeg-fix-vp9-hwaccel.patch`: upstream has VP9 VideoToolbox with `vp9_superframe_split`; the rest only worked around an Intel-Mac hang.
- `ffmpeg-fix-ios-hdr-texture.patch`: forced 10-bit video to 8-bit BGRA for OpenGL ES; dropped so 10-bit/HDR frames reach the AVSampleBufferDisplayLayer video output.
- `mpv-remove-libass.patch`: only for the audio-only variant, which is no longer built.


## Removed with the mpv 0.42.0 / FFmpeg 9.1 move (Dec 2026)

- `ffmpeg-fix-dash-base-url-escape.patch`: FFmpeg 9.1 escapes the BaseURL text itself.
