#!/bin/bash -e

cd /tmp
rm -rf morse_cli
git clone https://github.com/MorseMicro/morse_cli.git
cd morse_cli
git checkout mm8108-2.3.1
make -j"$(nproc)" CONFIG_MORSE_TRANS_NL80211=1
install -v -m 755 morse_cli /usr/sbin/morse_cli
cd /
rm -rf /tmp/morse_cli
