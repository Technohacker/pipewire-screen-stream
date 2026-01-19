#!/bin/sh
echo "Screen Share ID: $SCREEN_SHARE_ID"
echo "Pipewire FD: $PW_FD_NUM"
echo "Pipewire Node Num: $PW_NODE_NUM"

QUEUE_ELEM="queue leaky=no max-size-time=0 max-size-bytes=0"

CHANNEL_RTSP_PIPELINE="rtspclientsink name=s latency=0 location=rtsp://localhost:8554/$SCREEN_SHARE_ID protocols=udp"
CHANNEL_WHIP_PIPELINE="whipclientsink signaller::whip-endpoint=http://localhost:8889/$SCREEN_SHARE_ID/whip congestion-control=disabled do-retransmission=false name=sink"

# AUDIO_RAW_PIPELINE="pipewiresrc max-buffers=2 ! audioconvert"
AUDIO_RAW_PIPELINE="pulsesrc latency-time=1000 buffer-time=10000 ! audioconvert"
AUDIO_ENCODER_OPUS_PIPELINE="opusenc audio-type=restricted-lowdelay frame-size=10"

VIDEO_RAW_PIPELINE="pipewiresrc fd=$PW_FD_NUM path=$PW_NODE_NUM max-buffers=2 keepalive-time=50 ! videoconvert n-threads=0 ! videorate ! video/x-raw,framerate=60/1"

VIDEO_ENCODER_X264_PIPELINE="x264enc speed-preset=ultrafast bitrate=5000 tune=zerolatency sliced-threads=true byte-stream=true ! video/x-h264,profile=baseline"
VIDEO_ENCODER_OPENH264_PIPELINE="openh264enc complexity=low usage-type=screen ! video/x-h264,profile=baseline"
VIDEO_ENCODER_VAH264_PIPELINE="vah264enc ! video/x-h264,profile=constrained-baseline"

gst-launch-1.0 \
    $CHANNEL_WHIP_PIPELINE \
    $VIDEO_RAW_PIPELINE ! $VIDEO_ENCODER_X264_PIPELINE ! $QUEUE_ELEM name="video_sink" max-size-buffers=2 ! sink. \
    # $AUDIO_RAW_PIPELINE ! queue name="audio_sink" ! $AUDIO_ENCODER_OPUS_PIPELINE ! sink. \

# gst-launch-1.0 \
#     $CHANNEL_RTSP_PIPELINE \
#     $AUDIO_RAW_PIPELINE ! audio/x-raw,format=S16BE ! s.sink_1 \
#     # $VIDEO_RAW_PIPELINE ! queue $QUEUE_PARAMS name="video_sink" ! $VIDEO_ENCODER_X264_PIPELINE ! s.sink_0 \
