#!/bin/sh

PROJECT_DIR=`pwd`
QUADLETS_DIR=$HOME/.config/containers/systemd
PWSS_QUADLET_DEST=$QUADLETS_DIR/pw-screen-stream

mkdir -p $QUADLETS_DIR

if [ -d $PWSS_QUADLET_DEST ]; then
    read -p "$PWSS_QUADLET_DEST already exists. Remove (Y/N)? " choice
    case "$choice" in 
        y|Y ) echo "Removing";;
        n|N ) echo "Not removing. Quitting" && exit 1;;
        * ) echo "Invalid choice. Quitting" && exit 1;;
    esac

    rm -r $PWSS_QUADLET_DEST
fi

echo "Copying to $PWSS_QUADLET_DEST"
cp -r ./podman $PWSS_QUADLET_DEST

echo "Adjusting project path in quadlet file"
sed -i "s!PROJECT_PATH_GOES_HERE!$PROJECT_DIR!" $PWSS_QUADLET_DEST/pwss-screen-capturer.build

DAEMON_RELOAD="systemctl --user daemon-reload"
echo "Running $DAEMON_RELOAD"
$DAEMON_RELOAD
