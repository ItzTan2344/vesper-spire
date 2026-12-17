"""Launch rendered Godot on a private Win32 desktop without switching desktops."""

import ctypes as c
from ctypes.wintypes import DWORD, HANDLE, LPWSTR, WORD
import msvcrt
import os
from playtest import BACKGROUND
import subprocess
import tempfile
import uuid
import _winapi


class StartupInfo(c.Structure):
    _fields_ = [
        ("cb", DWORD), ("reserved", LPWSTR), ("desktop", LPWSTR), ("title", LPWSTR),
        ("geometry", DWORD * 7), ("flags", DWORD), ("show", WORD), ("size", WORD),
        ("reserved2", HANDLE), ("stdin", HANDLE), ("stdout", HANDLE), ("stderr", HANDLE),
        ("attributes", HANDLE),
    ]


class ProcessInfo(c.Structure):
    _fields_ = [("process", HANDLE), ("thread", HANDLE), ("pid", DWORD), ("tid", DWORD)]


user = c.WinDLL("user32", use_last_error=True)
kernel = c.WinDLL("kernel32", use_last_error=True)
user.CreateDesktopW.restype = HANDLE
user.CloseDesktop.argtypes = [HANDLE]


def run(command, cwd, env, timeout):
    name = "Vesper-" + uuid.uuid4().hex
    desktop = user.CreateDesktopW(name, None, None, 0, 0x0002, None)  # DESKTOP_CREATEWINDOW
    if not desktop:
        raise c.WinError(c.get_last_error())
    try:
        with tempfile.TemporaryFile() as log, open(os.devnull, "rb") as null:
            output = msvcrt.get_osfhandle(log.fileno())
            stdin = msvcrt.get_osfhandle(null.fileno())
            os.set_handle_inheritable(output, True)
            os.set_handle_inheritable(stdin, True)
            si = StartupInfo(cb=c.sizeof(StartupInfo), desktop=name, stdin=stdin,
                             stdout=output, stderr=output,
                             flags=subprocess.STARTF_USESTDHANDLES | subprocess.STARTF_USESHOWWINDOW)
            pi = ProcessInfo()
            args = c.create_unicode_buffer(subprocess.list2cmdline(command))
            block = c.create_unicode_buffer("".join(f"{k}={v}\0" for k, v in sorted(env.items())))
            # STARTUPINFOEX restricts inheritance to stdin and the capture log.
            size = c.c_size_t()
            init = kernel.InitializeProcThreadAttributeList
            init(None, 1, 0, c.byref(size))
            attributes = c.create_string_buffer(size.value)
            if not init(attributes, 1, 0, c.byref(size)):
                raise c.WinError(c.get_last_error())
            si.attributes = c.addressof(attributes)
            handles = (HANDLE * 2)(stdin, output)
            flags = BACKGROUND | 0x400 | 0x80000  # Unicode environment, extended startup info
            try:
                if not kernel.UpdateProcThreadAttribute(
                        attributes, 0, 0x20002, handles, c.sizeof(handles), None, None):
                    raise c.WinError(c.get_last_error())
                if not kernel.CreateProcessW(None, args, None, None, True, flags, block, str(cwd),
                                             c.byref(si), c.byref(pi)):
                    raise c.WinError(c.get_last_error())
            finally:
                kernel.DeleteProcThreadAttributeList(attributes)
            _winapi.CloseHandle(pi.thread)
            os.set_handle_inheritable(output, False)
            os.set_handle_inheritable(stdin, False)
            try:
                wait = _winapi.INFINITE if timeout is None else int(timeout * 1000)
                if _winapi.WaitForSingleObject(pi.process, wait) == _winapi.WAIT_TIMEOUT:
                    _winapi.TerminateProcess(pi.process, 1)
                    _winapi.WaitForSingleObject(pi.process, _winapi.INFINITE)
                    raise subprocess.TimeoutExpired(command, timeout)
                code = _winapi.GetExitCodeProcess(pi.process)
            finally:
                _winapi.CloseHandle(pi.process)
            log.seek(0)
            return subprocess.CompletedProcess(command, code, log.read().decode("utf-8", "replace"), "")
    finally:
        user.CloseDesktop(desktop)
