# Plus4MultiCart

Plus4MultiCart is a tool to build your own 32 Kb multi-program cartridges for the Commodore 16, 116 and Plus/4.

It is meant to be run on a PC. It was developed under Linux but should run anywhere a [Python interpreter](https://www.python.org/) and the [ACME assembler](https://sourceforge.net/projects/acme-crossass/) are available.

## The Program List
The starting point is the a JSON file, describing the contents of your multicart. You can have multiple ones, but the default one should be named `multicart.json`. Its contents should look like the following:

```
{
    "title": "MY OWN MULTICART",
    "programs": [
        {
            "program": "prg/p4wlatest.prg",
            "description": "PLUS4WORLD LATEST RELEASES"
        },
        {
            "program": "https://github.com/0cjs/cbm-filebrowser/raw/refs/heads/master/programs/fb16",
            "description": "CBM FILEBROWSER",
            "sha1sum": "328c02def80702c5e224e91404c1ab1428e55a10"
        }
    ]
}
```

The **title** is arbitrary and will be shown at the top of the screen in the program selection menu.

Other than that, the file shall contain a list of the programs to be included in the cartridge. The items of such list shall contain a **program** entry, ponting to the executable file, and a **description**, which will be shown in the program selection menu. As you can see, the program entry can either point to a local file or to a remote URL, which will be fetched automatically. Optionally, a **sha1sum** entry might also be present, containing the SHA-1 hash of the executable file, in order to make sure that it matches what was intended.

Another optional entry is **compress**, which shall be a boolean saying whether the program shall be [exomized](https://bitbucket.org/magli143/exomizer) or not, before being put into the cartridge. Not all programs will work when compressed, in particular, BASIC programs will not. By default (if no **compress** is specified), all non-BASIC programs will be compressed. Detection is based on some simple heuristics, so you might have to add the keyword from time to time.

You can add as many program entries as you like, or rather, until you run out of ROM space.

## The Include File
The JSON file shall then be processed through the `makecart.py` Python script, which will produce an include file to be included by the main assembly program. The script will fetch any remote executables, check the SHA-1 hashes and make sure that the selected programs can fit into the 32 kB cartridge.

## Assembly
The last step is building the actual cartridge image, by assembling `main.asm` together with the generated `multicart.inc` and producing `multicart.bin`. This is a raw cartridge image which can be flashed as-is on an ((E)(EP)ROM) and used with [a real cartridge](https://github.com/SukkoPera/OpenC16Cart).

## Make
If you have `make` on your system, you can simply run it, and the included makefile will perform all of the above steps automatically. If your JSON file is named anything other than `multicart.json`, then run:

```shell
$ make myowncart.json
```

If you don't have `make`, these are the steps you need to take:

- Create the JSON file by hand.
- Generate the include file with the Python script:
  
  `python3 makecart.py multicart.json -o multicart.inc`
- Assemble everything together:
  
  `acme -f plain -o multicart.bin multicart.inc main.asm`

## The Generated Cartridge
The generated cartridge will run from all the cartridge slots (i.e.: it can be installed in place of the internal 3+1 ROMs on the Plus/4, or run from an external cartridge configure as C1 or C2). In all cases, it will normally **not** start up by default, it will rather install its own banner on F1 (when installed in place of the 3+1 ROMs) or F2, through which the program menu will be shown, allowing programs to be started.

If you want the menu to be displayed immediately on power-up or reset, hold <key>SHIFT</key> (or engage <key>SHIFT LOCK</key>). You can also hold the number keys to start the corresponding program immediately (0 will start program 10).

All programs are copied to RAM first, and started from there.

## 64 kB Extension
When run from a real cartridge like OpenC16Cart V5 (from slots C1 or C2), a second 32 kB ROM can be added in order to achieve a total of 64 kB. All programs will be displayed and managed through a single menu.

To generate this extension ROM, see [Plus4MultiCartExtension](../Plus4MultiCartExtension), it works in pretty much the same way.
