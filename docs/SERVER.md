# Your own server

Status: ACTIVE. For a player who hosts. How the server works inside is in [systems/network/server.md](systems/network/server.md).

The server is the same program as the game, started with `--server`: it needs no window, no graphics card and no
separate download. If you only want to play with friends for an evening, «Multiplayer» → «Create a server» in the
game is enough. This page is for a server that runs by itself.

## Start it

**Linux**

```sh
mkdir cloeverden && cd cloeverden
curl -LO https://github.com/randomboygh/cloeverden/releases/latest/download/cloeverden-linux.tar.gz
tar xzf cloeverden-linux.tar.gz
cp server.example.cfg server.cfg
./run-server.sh --config server.cfg
```

**Windows:** download
[cloeverden-windows.zip](https://github.com/randomboygh/cloeverden/releases/latest/download/cloeverden-windows.zip),
unpack it, copy `server.example.cfg` to `server.cfg` and run `run-server.bat --config server.cfg`.

The server is ready when it says `listening on port 7777`. Players join through «Multiplayer» → «Join» by
`ws://<address of the computer>:7777`. To stop it type `stop`: the world is saved. The script starts the server again if
it crashes and keeps its log in `logs/`.

## Settings

**The smallest file** that makes sense, the rest is as it comes:

```ini
[server]
title="My server"
password="change-me"
```

A new world made with so short a file has the land of the game's first versions. For today's land (river systems,
climate zones, canyons, grottos) take the section `[world]` of the full file too.

**The full file**, [`server.example.cfg`](../assets/pc/server.example.cfg), lies beside the game: every setting with what
it does, the values it takes and an example. The values in it are the defaults.

Worth knowing:

- The file is read at the start. Restart the server after a change.
- A line that begins with `;` is a note. Your notes stay when the server changes a setting itself (the commands `motd`
  and `cheats`).
- A change of `seed` or of the land's settings in `[world]` starts another world. The old one stays on the disk.
- Options of the command line win over the file: `./run-server.sh --config server.cfg --port 7778`.
- Without `--config` the server reads `server.cfg` in the game's data folder. That one belongs to the window «Create a
  server», which writes it anew without your notes, so keep a file of your own.

## Docker

The Linux build has a `Dockerfile`. In the unpacked folder:

```sh
docker build -t cloeverden .
mkdir -p data && cp server.example.cfg data/server.cfg
docker run -d --name cloeverden --restart unless-stopped --user "$(id -u):$(id -g)" \
  -p 7777:7777 -v "$PWD/data:/data" cloeverden
```

`data/` keeps `server.cfg`, the worlds and the logs; it must belong to the user the container runs as. Leave `port=7777` in
the file and change the port outside: `-p 9000:7777`.

```sh
docker logs -f cloeverden                                            # the log
docker exec cloeverden sh -c 'echo "say Hello" > /tmp/commands'      # a command
docker stop cloeverden                                               # saves the world and stops
```

**A new version:** unpack the new build over the old one, build the image again, then `docker rm -f cloeverden` after
`docker stop` and the same `docker run`. The worlds stay in `data/`. Players need the same version as the server.

## Friends from the internet

- **With a port:** open TCP port 7777 in the firewall and forward it on the router. Friends with the game on a PC or a phone
  join by `ws://<your address>:7777`. The game in the browser takes only secure addresses (`wss://`): use the tunnel, or a
  reverse proxy with a certificate.
- **With the tunnel:** `tunnel=true` and `tunnel_fetch=true` in the file. The link for friends is in the log and is new at
  every start.

Set a password, or let in only those you name: `whitelist on`, `whitelist add <name>`.

## Commands

Type them where the server runs. `help` lists them all.

| Command | What it does |
|---|---|
| `who` | who is playing |
| `say <words>` | a line in everybody's chat |
| `op <name>` | makes a player a host: they may give commands in the chat, such as `/kick` |
| `kick <name>`, `ban <name>`, `unban <name>` | puts a player out, for now or for good |
| `whitelist on`, `whitelist add <name>` | only the players named may come in |
| `motd <text>` | the message of the day |
| `backup`, `backups`, `restore <number>` | makes a copy of the world, lists them, goes back to one |
| `load` | how the server keeps up |
| `stop` | saves the world and stops |

## Where the worlds are

Each world is a folder in `saves/` of the game's data:

- Linux: `~/.local/share/godot/app_userdata/Cloeverden/saves/`
- Windows: `%APPDATA%\Godot\app_userdata\Cloeverden\saves\`
- Docker: `data/godot/app_userdata/Cloeverden/saves/`

The world is saved every 10 seconds and when the server stops; a backup is made once a day into the world's `backups/`. To
move a world to another computer, stop the server and copy its folder.
