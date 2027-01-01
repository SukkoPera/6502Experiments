#!/usr/bin/env python3

import argparse
import hashlib
import io
import json
import os
import shutil
import subprocess
import sys

from urllib.request import urlopen, Request
from urllib.parse import urlparse
from pathlib import Path, PurePosixPath

CACHE_DIR = "tmp"

# This is because some servers block the default Python user-agent
USER_AGENT = "Mozilla/5.0"

# Exomizer executable
EXO_EXE = "exomizer"

# Take these from the symbol list file
payload_data_start = 0x8500
payload_data_start_ext = 0x8020
last_address = 0xFBFF

parser = argparse.ArgumentParser (description = "Process a multicart description file")
parser.add_argument (
    "input",
    type = Path,
    help = "Path to the multicart description file"
)
parser.add_argument (
    "-o", "--output",
    type = Path,
    help = "Path to the output file"
)
parser.add_argument(
    "-e", "--extension",
    action = "store_true",
    help = "Create description for extension ROM"
)

# It looks like BASIC programs do not like to be exomized...
def is_compressible (prog: Path):
    sys_token = 0x9e				# Euristics: 0x9e -> We have a SYS as the first program line -> Likely ASM
    with open(prog, "rb") as fp:
        b = fp.read(7)
        return b[6] == sys_token

def find_exomizer ():
    exo = shutil.which (EXO_EXE)
    if exo:
        print (f"Found exomizer binary: {exo}")
    else:
        print (f"Exomizer not found in path, compression will not be available")
    return exo

def exomize (infile, outfile):
    try:
        result = subprocess.run (
            [EXO_EXE, "level", "-M", "256", "-o", outfile, infile],
            check = True,
            capture_output = True,
            text = True
        )
        return result.stdout
    except subprocess.CalledProcessError as e:
        print ("Exomizer error:")
        print (e.stderr)
        raise

def checkSize (size):
    if size > last_address:
        print ("ERROR: Payload too large")
        sys.exit (10)

def needs_fetching (prog_str: str):
    return prog_str.startswith ("http://") or prog_str.startswith ("https://")

def make_cache_filename (url):
    filename = PurePosixPath (urlparse (url).path).name
    return Path (CACHE_DIR) / str (filename)

def check_cache (url):
    if not os.path.exists (CACHE_DIR):
        os.makedirs (CACHE_DIR)
    return make_cache_filename (url).exists ()

def fetch (url):
    fn = make_cache_filename (url)
    if not check_cache (url):
        print(f"Fetching {url} to {fn}")
        request = Request (url, headers = {"User-Agent": USER_AGENT})
        # ~ request = Request(url)
        with urlopen(request) as response:
            with open (fn, "wb") as output:
                shutil.copyfileobj(response, output)
    return fn

def sha1sum(filename: Path):
    digest = hashlib.sha1()
    with open(filename, "rb") as f:
        while chunk := f.read(65536):
            digest.update(chunk)
    return digest.hexdigest()

args = parser.parse_args ()

if args.output is None:
    args.output = os.path.splitext (args.input)[0] + ".inc"

exo = find_exomizer ()
can_compress = exo is not None

with open (args.input) as fin:
    cart = json.loads (fin.read ())
    output = io.StringIO ()

    if not args.extension:
        totsz = payload_data_start

        # Prepend selector menu entry
        programs = [{"program": "", "description": "MENU", "compress": False}]
        programs.extend (cart["programs"])
    else:
        totsz = payload_data_start_ext
        programs = cart["programs"]

    output.write ("!macro contents {\n")
    output.write ("\n")
    if not args.extension:
        print (cart["title"])

    # Payload table
    output.write (f"payload_table:\t\t; ${totsz:04x}\n")
    for i, program in enumerate (programs):
        prog_str = program["program"]
        desc = program["description"]

        if needs_fetching (prog_str):
            prog = fetch (prog_str)
            if "sha1sum" in program:
                sha1 = sha1sum(prog)
                if sha1 != program["sha1sum"]:
                    raise RuntimeError(f"SHA1 checksum for {prog} does not match: found {sha1}, expecting {program['sha1sum']}")
        else:
            prog = Path (prog_str)

        if not can_compress:
            compress = False
        elif "compress" in program:
            # We have an explicit indication whether to compress or not
            compress = program["compress"]
        else:
            # Use some heuristics:
            compress = is_compressible(prog)

        flags = [0x00, 0x00]
        if compress:
            flags[0] |= 1 << 0
        output.write (f"\t!byte <payload{i:02}_name, >payload{i:02}_name, <payload{i:02}_start, >payload{i:02}_start, <payload{i:02}_end, >payload{i:02}_end, ${flags[0]:02x}, ${flags[1]:02x}\n")
    output.write ("\t!byte $00, $00          ; End of table\n")
    output.write ("\n")
    totsz += len (programs) * 8 + 2

    # Cart name
    if not args.extension:
        output.write (f"cart_name:\t\t; ${totsz:04x}\n")
        output.write (f"\t!text \"{cart['title']}\", $00\n")
        output.write ("cart_name_len = * - cart_name - 1\n")
        output.write ("\n")
        totsz += len (cart["title"]) + 1

    # Actual payload name entries
    for i, program in enumerate (programs):
        prog, desc, *_ = program.values ()
        output.write (f"payload{i:02}_name:\t\t; ${totsz:04x}\n")
        output.write (f"\t!text \"{desc}\", $00\n")
        totsz += len (desc) + 1
    output.write ("\n");

    # Payloads
    total_payload_sz = 0
    for i, program in enumerate (programs):
        prog_str = program["program"]
        desc = program["description"]

        if len (prog_str) == 0:
            # Selector menu needs no entry, as it's already in the sources
            print (f"{i}: {desc}")
            continue

        # FIXME: Eliminate code duplication
        if needs_fetching (prog_str):
            prog = fetch (prog_str)
        else:
            prog = Path (prog_str)

        if not can_compress:
            compress = False
        elif "compress" in program:
            # We have an explicit indication whether to compress or not
            compress = program["compress"]
        else:
            # Use some heuristics:
            compress = is_compressible(prog)

        print (f"{i}: {desc} ({prog})", end = "")
        if compress:
            filename = Path (CACHE_DIR) / (prog.stem + ".prx")
            exomize (prog, filename)
            assert filename.exists()
            startOffset = 0
        else:
            filename = prog
            startOffset = 2

        size = filename.stat().st_size - startOffset
        total_payload_sz += size
        start = totsz
        end = totsz + size
        if filename != prog:
            origSize = prog.stat().st_size
            ratio = 100 * size / origSize
            print (f" -> {filename} ({ratio:.0f}%)")
        else:
            print ("")

        checkSize (end)
        output.write (f"payload{i:02}_start:\t\t; ${start:04x}\n")
        if startOffset == 0:
            output.write (f'\t!binary "{filename.as_posix ()}"\n')
        else:
            output.write (f'\t!binary "{filename.as_posix ()}",, 2\n')
        output.write (f"payload{i:02}_end:\n")
        totsz = end
    output.write ("\n");

    spaceLeft = last_address - totsz
    output.write (f"; ${totsz:04x} - {spaceLeft} bytes available\n")

    output.write ("}\n")

    with open (args.output, "w") as fout:
        fout.write (output.getvalue ())

print (f"Total payload size: {total_payload_sz} bytes")
# ~ print (f"Last used address: ${totsz:04x}")

print (f"Still available: {spaceLeft} bytes")
