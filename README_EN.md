# TF2 Classic Server Setup Script

**Language / Язык:** **English** | [Русский](README.md)

Simple script for automatic installation and configuration of TF2 Classic server on Ubuntu 24.04 LTS VPS.

> **Note**
> 
> This is an initial version of the script. All installation information is taken from https://wiki.tf2classic.com/wiki/Dedicated_Linux_server. In the future, I will be refining the script and making it more convenient. So that you can install plugins and make all necessary settings directly in the script, without having to click and figure things out oWo.
> 
> I'm still learning how this works, so don't judge too harshly :>
> 
> If you have any applications or useful links that can be studied, please send me a Pull Request or Issues
>
>Also, the latest dev version of sourcemod and metamod is currently installed.
## What does this script do?

The script automatically performs all necessary steps to install TF2 Classic server:

1. **Installs all dependencies** - required packages, libraries and tools
2. **Creates server user** - a special system user under which the server will run
3. **Installs TF2 server** - base TF2 dedicated server (required for TF2 Classic to work)
4. **Installs TF2 Classic server** - the TF2 Classic mod itself
5. **Fixes libraries** - creates necessary symlinks for proper operation
6. **Tests the server** (optional) - you can immediately check that everything works

## Requirements

- **OS**: Ubuntu 24.04 LTS

I used a VPS, the choice of where and how to buy it is up to you :> (I'm not going to advertise anyone). As the developers write, the main requirements are:

- A Linux server running Ubuntu Server* on an amd64 CPU** with root access
- At least 25GB of free storage
- A minimum of a ten megabit upload speed if you intend on hosting a server over the Internet, more will be needed if you host custom content
- Optional: An opened port on your firewall for the server if you want a persistent IP address (see this section on disabling the Steam Datagram Relay)
- Optional: An SSH/SFTP client if doing remote access/file management

## How to install?

### 1. Clone the repository on VPS

Connect to your VPS and clone the repository:

```bash
apt update && apt install -y git
git clone https://github.com/AkylKj/TF2Cl-SetupServer.git
cd TF2Cl-SetupServer
```

Or download the script directly:

```bash
wget https://raw.githubusercontent.com/AkylKj/TF2Cl-SetupServer/main/setup_tf2c.sh
chmod +x setup_tf2c.sh
```

### 2. Run the script

Run the script with root privileges:

```bash
sudo ./setup_tf2c.sh
```

Or if you're already root:

```bash
./setup_tf2c.sh
```

## What will the script ask?

### 1. Server username

The script will ask which user to run the server under:

```
Enter username to run the TF2 Classic server [srcds]:
```

- If you just press Enter - user `srcds` will be used (default)
- If you enter your own name - a new user with that name will be created
- If the user already exists - the script will simply use it

**Recommendation**: Leave `srcds` as default if you don't know what to choose.

### 2. Server testing

At the end of installation, the script will ask if you want to test the server:

```
Do you want to test the server now? (y/n) [n]:
```

- **y** or **yes** - will start the server on map `ctf_2fort` for testing
- **n** or just Enter - will skip the test (you can run it manually later)

**Important**: If you choose to test, the server will start and run until you stop it by pressing `Ctrl+C`.

### 3. Installing MetaMod:Source and SourceMod

After installing the main components, the script will ask if you want to install plugins:

```
Do you want to install MetaMod:Source and SourceMod? (y/n) [n]:
```

- **y** or **yes** - will install MetaMod:Source and SourceMod
- **n** or just Enter - will skip plugin installation

## What gets installed?

### Dependencies

- `steamcmd` - tool for downloading Steam servers
- Various libraries for 32-bit applications (needed for Source servers)
- `nano` - text editor for configuring configs
- Other required packages

### Servers

1. **TF2 Dedicated Server** (app ID: 232250)
   - Installed in `/home/<user>/tf`
   - This is the base TF2 server on which TF2 Classic runs

2. **TF2 Classic Server** (app ID: 3557020)
   - Installed in `/home/<user>/classified`
   - This is the TF2 Classic mod itself

### Fixes

The script automatically creates necessary symlinks for libraries:
- `libvstdlib.so` → `libvstdlib_srv.so`
- `steamclient.so` in directory `~/.steam/sdk64/`

Without these fixes, the server won't start!

### MetaMod:Source and SourceMod (optional)

The script can install **MetaMod:Source** and **SourceMod** - popular plugins for server management and other features, you install them yourself. There's a basic set of basic functions. The script will also ask if you want to install these plugins after installing the main components.

## Where are the server files located?

After installation, files will be located here:

- **TF2 server**: `/home/<user>/tf`
- **TF2 Classic server**: `/home/<user>/classified`

For example, if you used user `srcds`:
- `/home/srcds/tf`
- `/home/srcds/classified`

## How to start the server manually?

If you want to start the server after installation, run:

```bash
sudo -u <user> bash
cd ~/classified
./srcds.sh -tf_path ~/tf +map ctf_2fort
```

Replace `<user>` with the username you chose (default is `srcds`).

Also, all information about commands is available on the official TF2C developers website (See at the beginning)

---

**The best way to thank is to star the repository and write about errors or your applications :>**

**Good luck with your TF2 Classic server!** 🎮

