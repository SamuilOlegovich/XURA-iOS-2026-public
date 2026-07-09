# XURA — XRP Wallet & Gaming Platform

> **Non-custodial XRP Ledger wallet with built-in blockchain-powered games.**  
> iOS application written in Swift / SwiftUI · iOS 26+ · version 26.7.9  
> *Originally started as an XRP wallet experiment — rewritten in SwiftUI and actively maintained through 2026.*

---

## ⚠️ Important Notice / Важное предупреждение

**GAME SERVER IS NOT YET LIVE.**  
The gaming logic (Slot Machine, Roulette, Guess the Color, Guess the Number) requires a dedicated backend server that is currently under development. **Do NOT play with real XRP until the server goes live.** The author will announce availability separately.

> **Игровой сервер ещё не запущен.**  
> Игровая логика (слот-машина, рулетка, «Угадай цвет», «Угадай число») требует бэкенд-сервера, который сейчас в разработке. **Не играйте на реальный XRP до официального объявления запуска.**

---

## Screenshots

<p align="center">
  <img src="screenshots/01_onboarding_1.png"      width="22%">
  <img src="screenshots/02_onboarding_2.png"      width="22%">
  <img src="screenshots/03_onboarding_3.png"      width="22%">
  <img src="screenshots/04_onboarding_4.png"      width="22%">
</p>

<p align="center">
  <img src="screenshots/05_set_password.png"       width="22%">
  <img src="screenshots/06_create_or_restore.png"  width="22%">
  <img src="screenshots/07_create_wallet_seed.png" width="22%">
  <img src="screenshots/08_restore_wallet.png"     width="22%">
</p>

<p align="center">
  <img src="screenshots/09_enter_password.png"     width="22%">
  <img src="screenshots/10_main_wallet.png"        width="22%">
  <img src="screenshots/11_send_payment.png"       width="22%">
  <img src="screenshots/12_receive_payment.png"    width="22%">
</p>

<p align="center">
  <img src="screenshots/13_transaction_history.png" width="22%">
  <img src="screenshots/14_select_game.png"         width="22%">
  <img src="screenshots/15_slot_game.png"           width="22%">
  <img src="screenshots/16_color_game.png"          width="22%">
</p>

<p align="center">
  <img src="screenshots/17_number_game.png"   width="22%">
  <img src="screenshots/18_roulette_game.png" width="22%">
  <img src="screenshots/19_win_screen.png"    width="22%">
  <img src="screenshots/20_lost_screen.png"   width="22%">
</p>

<p align="center">
  <img src="screenshots/21_settings.png"       width="22%">
  <img src="screenshots/22_select_language.png" width="22%">
  <img src="screenshots/23_referral.png"        width="22%">
  <img src="screenshots/24_become_referral.png" width="22%">
</p>

<p align="center">
  <img src="screenshots/25_rules_slot.png"     width="22%">
  <img src="screenshots/26_rules_roulette.png" width="22%">
  <img src="screenshots/30_roulette_wheel.png" width="22%">
</p>

<p align="center">
  <img src="screenshots/13_transaction_history.png"  width="22%">
  <img src="screenshots/27_slot_tx_detail.png"       width="22%">
  <img src="screenshots/28_roulette_tx_detail.png"   width="22%">
  <img src="screenshots/29_roulette_win_detail.png"  width="22%">
</p>

---

## What is XURA?

XURA is a **non-custodial mobile wallet** for the XRP Ledger blockchain combined with a **blockchain-verifiable gaming platform** where every bet is a real on-chain XRP transaction. The game outcome is determined by the server and returned as a signed XRPL payment — verifiable on-chain, no trusted third party for the money flow.

The wallet side works fully **right now** on XRPL Mainnet. The game side requires the backend server (ETA: coming weeks).

---

## Vision: The Future of On-Chain Gaming

**XURA is a proof-of-concept, not just a product.**

This implementation demonstrates how on-chain gaming *should* work — transparent, non-custodial, and verifiable by anyone. The XRP Ledger is the first chain we built on, but **the architecture is blockchain-agnostic**:

> The same pattern — *non-custodial wallet + on-chain bets as real transactions + server-signed payouts verifiable on-chain* — applies equally to **Ethereum, Solana, Stellar, TON, Tron**, or any account-based or UTXO chain that supports memos/data fields on transactions.

We believe this is how gambling should look in the future:
- No casino account, no deposit, no withdrawal request
- Every bet is a native blockchain transaction
- The server cannot cheat — every outcome is signed and verifiable
- Users keep custody of funds at all times

**XURA on XRPL is the reference implementation. The model scales to any chain.**

---

## Why XURA?

Unlike traditional crypto casinos, XURA never holds your funds:

| Feature | Traditional Casino | XURA |
|---------|-------------------|------|
| Fund custody | Platform | User (non-custodial) |
| Deposits | Internal balance | Direct XRPL transaction |
| Withdrawals | Request required | Not required — funds stay on-chain |
| Result transparency | Limited | Every bet verifiable on-chain |
| Private key | Not applicable | Never leaves your device |

Every winning payout is sent directly back to your wallet address — no withdrawal requests, no hidden balances, no trust required.

---

## Features

### Wallet
| Feature | Details |
|---------|---------|
| Create wallet | Generates a new XRPL ed25519 keypair; seed displayed once and secured immediately in Keychain |
| Restore wallet | Import any XRPL account via `sEd…` seed phrase |
| Send XRP | Address input by hand or QR scan; destination tag support; password confirmation dialog |
| Receive XRP | Your address as QR code + one-tap copy |
| Transaction history | Real-time list with detail sheet; incoming/outgoing via WebSocket subscription |
| Balance | Live balance updated over persistent WebSocket actor to `wss://xrplcluster.com` |
| Testnet mode | Switch to XRPL Altnet for development without real funds |

### Security
| Feature | Details |
|---------|---------|
| iOS Keychain AES-256-GCM | Seed phrase is encrypted with `CryptoKit.AES.GCM`; the symmetric key lives in the Keychain — never exposed in plaintext |
| Face ID / Touch ID | Biometric unlock via `LocalAuthentication` framework |
| App password (PBKDF2) | Optional PIN/password derived with PBKDF2-HMAC-SHA1 via CommonCrypto as a fallback or primary lock |
| Inactivity auto-lock | Screen locks after a configurable idle period (`InactivityGuard`) |
| Jailbreak detection | Checks for Cydia, suspicious filesystem paths, and writable system directories |

### Games *(backend required — not yet live)*
| Game | Mechanic | Payout |
|------|----------|--------|
| Slot Machine | 3×3 reels · 5 paylines (horizontal + diagonal) · 7 symbols | **×2 – ×100** |
| Guess the Color | Pick Red or Black | **×2** |
| Guess the Number | Pick 1–36 | **×36** |
| European Roulette | Full table (straight, red/black, odd/even, dozens, columns) | **×2 – ×36** |

**Slot Machine symbol table:**

| Symbol | Label | Multiplier |
|--------|-------|-----------|
| XRP | XRP | ×2 |
| Rocket | RKT | ×5 |
| Moon | MOON | ×10 |
| Diamond | DIA | ×20 |
| Whale | WHAL | ×50 |
| Jackpot | JKPT | **×100** |
| Wild | WILD | substitutes any symbol |

All bets are sent as real XRPL transactions with a structured memo. The server responds with a signed payment and a memo that the client verifies on-chain.

### Haptics
Full haptic feedback system built on `UIImpactFeedbackGenerator` and `CoreHaptics`:
- Style-ladder intensity: **SOFT / NORMAL / STRONG** (configurable in Settings)
- Slot reels: spin tick, sequential reel-stop, final result impact
- Roulette wheel: spin start, deceleration stop
- AirDrop-style send pattern on payment confirmation
- Scroll feedback in all scrollable screens

### Audio
`AudioManager` with per-event sound effects: spin, reel stops, win, lose, bet placement, send confirmation.

### Referral System
- Become a referral partner by recording a **66 XRP on-chain registration fee** — partially recoverable (13 XRP refunded on exit). The fee is a blockchain record, not a payment to the app.
- Enter a referral code to earn bonus lives and participate in daily prize draws
- Full referral management UI (become / restore / view your referrals)

### Internationalisation
10 languages out of the box: **English 🇬🇧, Russian 🇷🇺, Chinese 🇨🇳, Hindi 🇮🇳, Spanish 🇪🇸, French 🇫🇷, German 🇩🇪, Arabic 🇸🇦, Portuguese 🇧🇷, Bengali 🇧🇩**

---

## Architecture

```
Swift 5 · SwiftUI · @Observable · NavigationStack

XURA/
├── Audio/              — AudioManager (AVFoundation)
├── Components/         — Reusable SwiftUI views (SlotReelView, RouletteWheelSpinner, XuraCardButton, …)
├── Core/               — HapticManager, Colors, Gradients, Typography, BetAmountFormatter
├── Crypto/             — Pure-Swift ed25519 wallet: XRPWallet, Base58, RIPEMD160
├── Game/               — GameCalculator, SlotReelStrip, SlotSymbol, ServerResponseParser
├── Navigation/         — AppCoordinator (@Observable), AppRoute, MainTabView
├── Network/            — XrplClient (URLSession), XrplWebSocket (actor), XrplTxSigner, NetworkConfig
├── Prefs/              — UserPrefs, PrefsKeys (UserDefaults wrappers)
├── Security/           — KeychainHelper, SeedStorage (AES-GCM), PasswordCipher (PBKDF2),
│                         BiometricManager (LocalAuthentication), InactivityGuard, JailbreakDetector
└── Views/
    ├── Auth/           — EnterPasswordView, SetPasswordView, ChangePasswordView
    ├── Games/          — SelectGameView, SlotGameView, SlotSpinView, SlotResultView,
    │                     RouletteGameView, ColorGameView, NumberGameView,
    │                     WinView, LostView, GameResultOverlay, Rules*View
    ├── Onboarding/     — OnboardingView
    ├── Referral/       — ReferralView, BecomeReferralView, YourReferralView, …
    ├── Settings/       — SettingsView, InfoView, SelectLanguageView, DevSettingsView
    ├── Splash/         — SplashView
    └── Wallet/         — WalletView, CreateWalletView, RestoreWalletView, VerifyWalletView,
                          SendPaymentView, ReceivePaymentView, TransactionHistoryView, TxDetailSheet
```

**No third-party dependencies.** Everything is built on Apple frameworks:
- `CryptoKit` — AES-256-GCM seed encryption, ed25519 key derivation
- `CommonCrypto` — PBKDF2 password hashing
- `Security` — Keychain read/write (`SecItemAdd`, `SecItemCopyMatching`)
- `LocalAuthentication` — Face ID / Touch ID
- `AVFoundation` — Audio playback
- `CoreHaptics` — Advanced haptic patterns
- `URLSession` / `URLSessionWebSocketTask` — XRPL RPC and WebSocket

---

## Crypto: ed25519 Wallet

The wallet uses **ed25519** (same as `xrpl4j` `Seed.ed25519Seed()` on Android) — not the legacy secp256k1. Seeds are encoded as `sEd…` base58check strings with the XRPL ed25519 prefix `[0x01, 0xE1, 0x4B]`. Private key derivation follows the XRPL spec: SHA-512 half of the raw seed bytes.

All cryptographic operations run **on-device in pure Swift** — no network call required to create or restore a wallet.

---

## How to Build

### Prerequisites
| Tool | Version |
|------|---------|
| Xcode | 26.x (or latest) |
| Swift | 5.0+ |
| iOS SDK | 26.5+ |
| Deployment target | iOS 26+ |

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/SamuilOlegovich/XURA-iOS-2026.git
cd XURA-iOS-2026/XURA

# 2. Open in Xcode
open XURA.xcodeproj

# 3. Select a simulator or a connected device, then Build & Run (⌘R)
```

No package manager (SPM / CocoaPods / Carthage) is required — the project has **zero external dependencies**.

### Release build

Set your Team and Bundle ID in **Signing & Capabilities**, then select **Product → Archive** in Xcode. Follow the standard App Store distribution flow.

---

## Network

| Network | RPC | WebSocket |
|---------|-----|-----------|
| Mainnet | `https://s1.ripple.com:51234` | `wss://xrplcluster.com` |
| Testnet | `https://s.altnet.rippletest.net:51234` | `wss://s.altnet.rippletest.net:51233` |

Switch between networks in **Settings → DEV panel** (visible in debug builds). Game server addresses are stored per-network and can be overridden for self-hosted backends.

---

## Game Protocol (for backend implementors)

Each bet is an XRPL Payment to the game server address with a UTF-8 memo:

```
Client → Server  (bet):
  XRPL Payment to <game server address>
  MemoData: HEX("SLOT:{bet_xrp}:{referral}")          ← Slot Machine
  MemoData: HEX("COLOR:{R|B}:{bet_xrp}:{referral}")   ← Guess the Color
  MemoData: HEX("NUM:{1-36}:{bet_xrp}:{referral}")    ← Guess the Number
  MemoData: HEX("BET:R:{bets_json}:{referral}")        ← Roulette

Server → Client  (result):
  XRPL Payment back to player address
  MemoData: HEX("SLOT:{p0},{p1},{p2}:WIN|LOSE")       ← Slot Machine
  MemoData: HEX("WIN:{number}")                        ← other games
  MemoData: HEX("LOSE:{number}")
```

The client subscribes to its own XRPL address via WebSocket and receives the result transaction in real time. If the player SKIPs before the result arrives, the `AppCoordinator` continues listening in the background and surfaces the result via an overlay (`GameResultOverlay` / `SlotResultView`) on any screen.

---

## Android counterpart

The iOS app is the SwiftUI sister of the **XURA Android** app (Java, MVVM, Dagger Hilt). Both share the same XRPL wallet format (ed25519 / `sEd…` seeds), the same game server protocol, and the same referral system — accounts are fully interoperable across platforms.

→ [XURA Android (public)](https://github.com/SamuilOlegovich/XURA-ANDROID-2026-public)

---

## Disclaimer

XURA does not provide financial or investment advice. Cryptocurrency values are volatile and all transactions on the XRP Ledger are irreversible.

Users are solely responsible for complying with local laws and regulations regarding cryptocurrency ownership and online gaming. Availability of gaming features may be restricted or prohibited in certain jurisdictions.

**Use at your own risk.**

---

## License & Usage

**The wallet functionality is free to use for non-commercial purposes.**

You are welcome to use this application as a personal XRP crypto wallet at no charge, with no restrictions, as long as use is **non-commercial**.

**The game server (backend) is proprietary and not included in this repository.**  
The gaming logic in this app is intentionally inoperative without the server — do not attempt to play with real XRP until the official launch announcement.

**For any commercial use, integration, licensing, or partnership proposals — please contact the author directly to negotiate terms.**

> **License (short):**  
> Use as a non-commercial crypto wallet — permitted.  
> Game logic does not work without the server — do not play with real XRP.  
> For any commercial proposals or use — contact the author, we will negotiate.

---

## Contact

- **GitHub:** [SamuilOlegovich](https://github.com/SamuilOlegovich)
- **Email:** samuilolegovich@gmail.com

---

## Roadmap

- [x] Non-custodial XRP wallet (mainnet ready)
- [x] Face ID / Touch ID + password security
- [x] QR send/receive (AVFoundation scanner)
- [x] Transaction history with detail sheet
- [x] European Roulette UI + protocol
- [x] Guess the Color / Guess the Number UI + protocol
- [x] Slot Machine (3×3, 5 paylines, 7 symbols) UI + protocol
- [x] Referral system on-chain
- [x] 10-language localisation
- [x] Haptic feedback system (CoreHaptics)
- [x] Audio system (AVFoundation)
- [ ] **Game server launch** — ETA: coming weeks
- [ ] Push notifications for incoming payments
- [ ] App Store release

---

*Built with ❤️ on the XRP Ledger.*
