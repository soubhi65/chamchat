# ChamChat server

`chamchat-server-setup.sh` turns a fresh Ubuntu 24.04 VPS into the ChamChat message relay (SMP), file server (XFTP) and call server (coturn). Run it as root from this folder. It's safe to run again: server keys and passwords are created on the server and kept.

`invite-page/` is what people see when they open a ChamChat invitation in a browser. smp-server rewrites its own pages at every start, so `chamchat-pages` puts these back each time.
