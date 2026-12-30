"""Offline guard installed automatically for child Python processes when
MARMOT_OFFLINE=1 is present in the environment (added via PYTHONPATH by
scripts/hermetic.py). Blocks outbound socket operations fail-closed."""
import os

if os.environ.get("MARMOT_OFFLINE") == "1":
    import socket

    class OfflineError(OSError):
        pass

    def _blocked(*args, **kwargs):
        raise OfflineError("network access is disabled in offline verification mode")

    socket.socket.connect = _blocked
    socket.socket.connect_ex = _blocked
    socket.create_connection = _blocked
    socket.getaddrinfo = _blocked
    socket.gethostbyname = _blocked
