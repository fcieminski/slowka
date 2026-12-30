#!/bin/bash
exec ssh -F "$(dirname "$0")/ssh-config" server
