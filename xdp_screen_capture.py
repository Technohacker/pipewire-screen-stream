import asyncio
from dbus_next.aio.message_bus import MessageBus
from dbus_next.signature import Variant
import os
import signal

# FIXME: Resolves https://github.com/altdesktop/python-dbus-next/issues/122
from dbus_next import introspection
introspection.assert_member_name_valid = lambda name: None

PORTAL_SERVICE_NAME = "org.freedesktop.portal.Desktop"

PORTAL_OBJ_PATH = "/org/freedesktop/portal/desktop"

REQUEST_INTERFACE_NAME = "org.freedesktop.portal.Request"
SCREENCAST_INTERFACE_NAME = "org.freedesktop.portal.ScreenCast"

async def main():
    loop = asyncio.get_running_loop()

    # Connect to dbus
    bus = await MessageBus(negotiate_unix_fd=True).connect()

    # Get a reference to the XDG Portal Object
    portal_introspection = await bus.introspect(
        bus_name=PORTAL_SERVICE_NAME,
        path=PORTAL_OBJ_PATH,
    )
    portal_proxy = bus.get_proxy_object(
        bus_name=PORTAL_SERVICE_NAME,
        path=PORTAL_OBJ_PATH,
        introspection=portal_introspection,
    )

    # Ask for the ScreenCast interface
    screencast_portal = portal_proxy.get_interface(SCREENCAST_INTERFACE_NAME)

    async def wait_for_response(request_call):
        # Make the request call
        request_path = await request_call

        # Get a reference to the Request object
        request_introspection = await bus.introspect(
            bus_name=PORTAL_SERVICE_NAME,
            path=request_path,
        )
        request_proxy = bus.get_proxy_object(
            bus_name=PORTAL_SERVICE_NAME,
            path=request_path,
            introspection=request_introspection,
        )
        request_interface = request_proxy.get_interface(REQUEST_INTERFACE_NAME)

        # Create a future to handle the Response signal
        req_done = asyncio.get_running_loop().create_future()
        callback = lambda response, results: req_done.set_result((response, results))

        # Register the callback
        request_interface.on_response(callback)
        # Wait for the future
        (response, results) = await req_done
        # Deactivate the callback
        request_interface.off_response(callback)

        if response != 0:
            raise RuntimeError("Portal returned an unsuccessful response")

        # And return
        return results

    # Create the ScreenCast session
    results = await wait_for_response(screencast_portal.call_create_session({
        "handle_token": Variant("s", "screencast_req1"),
        "session_handle_token": Variant("s", "screencast_sess"),
    }))

    session_path: Variant = results["session_handle"]
    session_proxy = bus.get_proxy_object(
        bus_name=PORTAL_SERVICE_NAME,
        path=session_path.value,
        introspection=portal_introspection,
    )

    # Ask for a source
    await screencast_portal.call_select_sources(
        session_proxy.path,
        {
            "handle_token": Variant("s", "screencast_req2"),
            "types": Variant("u", 1 | 2 | 4),
            "cursor_mode": Variant("u", 2),
        }
    )

    # Start the session
    results = await wait_for_response(screencast_portal.call_start(
        session_proxy.path,
        "",
        {
            "handle_token": Variant("s", "screencast_req3"),
        }
    ))

    # Grab the selected source
    (stream_node_id, stream_props) = results["streams"].value[0]
    # stream_resolution = stream_props["size"].value
    # print(stream_node_id, stream_resolution)

    # Ask for a PipeWire FD
    fd = await screencast_portal.call_open_pipe_wire_remote(
        session_proxy.path,
        {
            "handle_token": Variant("s", "screencast_req3"),
        }
    )

    # And launch the encoder script with the FD passed along
    env = os.environ.copy()
    env["PW_FD_NUM"] = str(fd)
    env["PW_NODE_NUM"] = str(stream_node_id)

    process = await asyncio.subprocess.create_subprocess_exec(
        program="./gst-pipeline.sh",
        env=env,
        pass_fds=[fd],
    )

    # Wait for the process to stop
    await process.wait()

    # Finally, disconnect from dbus
    bus.disconnect()
    await bus.wait_for_disconnect()

if __name__ == "__main__":
    asyncio.run(main())
