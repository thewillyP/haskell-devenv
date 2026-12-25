# haskell-devenv

A development environment for Haskell projects: GHC 9.12.4, Cabal, Stack, HLS, a debugger, hlint, ormolu, SDL2, LLVM, git,
SSH, the AWS command line tools and a desktop for programs that open a window. It runs on Intel and on Apple chips, with
Docker and with Singularity or Apptainer.

| tag | |
|---|---|
| `ghcr.io/thewillyp/haskell-devenv:9.12` | the newest build |
| `ghcr.io/thewillyp/haskell-devenv:9.12-<number>` | one build, never changed afterwards |

## Start it

`devserver` starts the desktop and SSH on port 2003.

```
docker run --rm -d --name haskell -p 127.0.0.1:2003:2003 -v haskellhome:/root -v ~/dev:/root/dev ghcr.io/thewillyp/haskell-devenv:9.12 devserver
singularity exec --containall --fakeroot --overlay haskell.ext3 --bind ~/dev:/root/dev docker://ghcr.io/thewillyp/haskell-devenv:9.12 devserver
```

SSH accepts keys only. Put your public key in `/root/.ssh/authorized_keys` once. Singularity shares the network of the
machine, so two containers on one machine need different SSH ports: `--env SSH_PORT=2005`.

## Log in and see the desktop

Add this to `~/.ssh/config` on your computer:

```
Host haskell-devenv
    HostName 127.0.0.1
    Port 2003
    User root
    LocalForward 5901 /tmp/desktop
```

`ssh haskell-devenv` logs in. While it is open, `open vnc://localhost:5901` on a Mac shows the desktop in Screen Sharing.
Any other VNC viewer works too.

The password is `haskell`. It is not a secret: the desktop has no network port, so the only way in is SSH with your key.
A program started in the SSH session opens its window there. The processor draws it, not a graphics card.

## Work on a project

```
cabal update
cabal run
```

`cabal update` is needed once per home folder. Number-heavy code can run faster with `ghc-options: -O2 -fllvm`.
