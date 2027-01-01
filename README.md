<div align="center">

<img src="assets/dragon.svg" alt="OMAR Forge by Omar Cherigui" width="440">

### Forge a fresh Termux into a developer terminal with one command

![Version](https://img.shields.io/badge/version-1.0.0-ff3b3b)
![Shell](https://img.shields.io/badge/shell-POSIX%20sh-818cf8)
![License](https://img.shields.io/badge/license-MIT-f472b6)
[![Stars](https://img.shields.io/github/stars/Omarstitten32/omarforge?style=social)](https://github.com/Omarstitten32/omarforge/stargazers)

</div>

## 🚀 Install

```sh
curl -fsSL https://raw.githubusercontent.com/Omarstitten32/omarforge/main/install.sh | sh
```

Tap **Allow** if Android asks for storage access. Nothing else to press.

## 📋 Requirements

| Item | Needed |
|---|---|
| Android | 7.0 or newer recommended |
| App | Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or [GitHub](https://github.com/termux/termux-app/releases), or a compatible fork |
| Network | Internet connection |
| Tools | `curl` (if missing: `pkg install curl`) |
| Root | Not needed |

## 🎬 What you will see

1. **Loading panel:** six gradient bars with real `apt` progress, inside a frame that ends bright green.
2. **Welcome card:** the red dragon, your device and the installed tools.
3. **A clean prompt** in your home folder.

## 🧰 What gets installed

- `zsh` with history suggestions and syntax highlighting
- `git`, `curl`, `python`, `proot-distro`
- A colorful prompt with the Git branch

A tool that your build does not offer is skipped. Your old `.zshrc` is backed up.

## ⚡ Shortcuts

| Command | Action |
|---|---|
| `5` | Open the Download folder |
| `up` | Update all packages |
| `ll` | Detailed file list |

Your own settings go in `~/.zshrc.local`.

## ✅ Tested on

Termux RE, ARM 32-bit, Android 14. The script is designed to adapt to other builds and CPUs; please [report](https://github.com/Omarstitten32/omarforge/issues) any that fails and attach `~/omarforge.log`.

## 🔍 Read before you run

```sh
curl -fsSLO https://raw.githubusercontent.com/Omarstitten32/omarforge/main/install.sh
less install.sh
```

## 🧹 Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/Omarstitten32/omarforge/main/install.sh | sh -s -- --uninstall
```

<div align="center">

**Crafted by Omar Cherigui** · [MIT License](LICENSE)

</div>
