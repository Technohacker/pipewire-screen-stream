FROM alpine:latest

RUN apk add --no-cache \
    python3 py3-dbus-next \
    gstreamer gstreamer-tools \
    gst-plugins-base gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav \
    gst-plugins-rs-rswebrtc libnice-gstreamer \
    gst-plugin-pipewire

WORKDIR /opt/pw-screen-stream
COPY xdp_screen_capture.py gst-pipeline.sh ./

CMD [ "python3", "xdp_screen_capture.py" ]
