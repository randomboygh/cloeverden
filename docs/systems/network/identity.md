# Who a player is to a server

Part of [Protocol and server](../network.md). Status: ACTIVE (decision 245, queue 2ю item 1). No Russian copy yet
(the weekly thread makes it).

**What the player sees.** They come in to their own character on a server whatever its address is (a tunnel's is a new
one at every start) and in a copy of the world a friend opened on another computer. A server that only calls itself
their friend's world gets nothing it could play for them with.

**How.** A player is the key pair of their device (RSA, 2048 bits), made once before the first server is joined. The
public half is said to every server and names the player there; the private half never leaves the device. So nothing
is kept by address, and no world has to prove which one it is.

| What | Where | Secret |
|---|---|---|
| The key pair | the device: `user://player.key` (`PlayerKey`), in the saves' export too | yes: whoever has the file is the player everywhere |
| Who the player is, `Account.key` | the server: `h:` + SHA-256 of the public half (`Seal.name_of`), in `access.json`; its first 32 digits name the record `players/<…>.json` | no |
| What the player's map of a server's world is kept under, on their device | told by the server at each join: a hash of the world's number and of who the player is (`WorldStore.map_name`, [../saving.md](../saving.md)) | no; it opens nothing, and says nothing of the number |
| The keys servers gave before protocol 16 | the device: `user://servers.cfg`, section `keys`, by address; the server keeps their hashes in the same places | yes, until the character has gone over |

## Coming in

```
game                                                       server
HELLO [version, code, name, public half, 16 random bytes] ──▶  shape and versions (`_speaks`), else the refusal `version`
      ◀── {"ok": true, "secret": 32 bytes made for this connection, encrypted to the public half}
the private half reads the secret; from here on every message, both ways, ends with a tag (Seal)
ENTER [the password's proof, the mods' files, the looks, the old keys hidden] ──▶  the tag right? let in or refused (`_enter`)
      ◀── the welcome, or a refusal
```

- **The seal** (`src/shared/net/seal.gd`): the tag is the first 16 bytes of an HMAC-SHA-256 over the message's number in
  turn and the message, with a key for each way made of the secret and the HELLO as it was sent. One who said another's
  public half cannot read the secret, so their first message has a wrong tag. One who stands between can pass the
  messages on, as a tunnel does, and nothing more: a message changed, added, held back, repeated or sent back ends the
  connection (`CLOSE_SEAL` 4006 and an entry `seal` in the security log; the game takes the link for lost and joins
  again). The name is safe in the plain HELLO: another name there gives other tags. Each tag is looked at as its
  message comes (`Server._opened`), also when the message then waits for its turn (`WORK_SHARE`), and that work is
  counted to the connection; a message let go for its pace moves the count on (`Seal.skip`).
- The tags do not hide the messages: over `ws://` whoever is on the way reads them, `wss://` (a tunnel) encrypts them.
  The password, the old keys and the private half are never among them.
- **The password** goes as its proof (`Seal.proof`), an HMAC of it made for this connection alone. A server that was
  given the proof can still try weak passwords against it: another reason for a password of one's own per server.
- An answer the device cannot read gives it a random secret, not an error: a hostile server is not told whether its
  bytes decrypted.
- In a browser the page makes the pair in the background (WebCrypto, 0.3 s; the engine would freeze a phone's page for
  seconds): `PlayerKey.mine` gives null meanwhile and `ServerLink.wait_welcome` asks again each frame.
- A file that cannot be read is set aside as `player.key.bad`, never written over. The saves' import brings a key only to
  a device that has none, so nobody turns into another player by taking a file in ([../saving.md](../saving.md)).
- A bot of the game (`--bot`) makes a pair for each run; the server's own bots are `bot:<number>`, which no player can be.

## Characters of before protocol 16

A server gave each player a key of 32 hex digits, the game kept it by the server's address, and the player's record is
named after its hash. The game shows a server all such keys it has (`ServerList.old_keys`, `OldKeys.MOST` 64), wherever
it came to: for each a mark of the key's hash and the key under a mask, both made of the seal's secret and of that hash
(`src/shared/net/old_keys.gd`). Only one who has the hash can find and read a key, so a stranger's server learns
nothing but how many there are.

When the device has no character in the world yet and the password is right, the server looks the keys up among its
records and its lists (`Server._come_over`, `BY_KEY`): the record saved last takes the name of the device's key, and the
bans, the roles, the rights and the place on the whitelist go with it. The old key is nobody's from then on.

## What it does not guard against

- Whoever has `player.key` (a copy of the device's files, the saves' export) is the player on every server.
- Two servers can tell by the public half that the same player comes to both.
- Losing the file (a phone lost, the browser's data cleared) makes a new player everywhere; the way back is the queue's
  item 4, a code of the character.
- One who holds a copy of the world's folder can read the old key of a player who comes to that copy before they have
  come once to the world itself with their device's key. After that the old key opens nothing.

## Cost

Measured here (PC; a phone is 4–5 times slower): the pair 30–130 ms once; the server's answer 0.1 ms, reading it
3 ms (16 ms in a browser); a tag 2 µs for a message of 100 bytes, 0.2 ms for one of 50 KB, about the same in a browser.

## Tests

`tests/unit/seal_test.gd` (the seal, the old keys, the device's file), `tests/unit/security_test.gd` `_test_identity`
(one who stands between, one who says another's public half or an old HELLO, characters going over), `tests/server_test.gd`
(the same character after a restart at another port, in a copy of the world's folder, and by an old key). A test that
sends raw bytes once a game is in sends them sealed, `socket.seal.put(socket.ws, bytes)`: a bare `put_packet` has no tag
and ends the connection.
