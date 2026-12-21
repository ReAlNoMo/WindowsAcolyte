# 🔒 Security Policy

WindowsAcolyte includes modules that interact with:

* Windows Registry
* Security settings
* Performance configurations
* Network settings
* Administrative system functions

Because of the elevated nature of certain modules, responsible security reporting is highly encouraged.

---

## 🛡️ Supported Versions

Only the latest stable release receives active security updates and vulnerability patches.

| Version | Supported |
| ------- | --------- |
| 2.1.16  | ✅ Yes     |
| Earlier 2.1.x | ❌ No |
| 2.0.x   | ❌ No      |
| 1.9.x   | ❌ No      |
| 1.8.x   | ❌ No      |
| 1.7.x   | ❌ No      |
| 1.6.x   | ❌ No      |
| 1.5.x   | ❌ No      |
| 1.4.x   | ❌ No      |
| 1.3.x   | ❌ No      |
| 1.2.x   | ❌ No      |
| 1.1.x   | ❌ No      |
| 1.0.x   | ❌ No      |
| < 1.0   | ❌ No      |

---

## 🚨 Reporting a Vulnerability

If you discover a security vulnerability, privilege escalation issue, unsafe script behavior, or dangerous configuration flaw, please report it responsibly.

### 📩 Preferred Reporting Method

Please use a [private GitHub security advisory](https://github.com/ReAlNoMo/WindowsAcolyte/security/advisories/new) if private reporting is available for this repository.

### If private advisories are unavailable

Do not post exploit details, proof-of-concept code, credentials or sensitive information in a public issue. A public issue may ask the maintainer for a private reporting channel without disclosing the vulnerability. No separate private contact address is currently documented; a private fallback is therefore not guaranteed.

---

## 📋 Please Include:

* A clear description of the vulnerability
* Affected module(s)
* Steps to reproduce
* Potential impact
* Screenshots / logs if applicable
* Suggested mitigation (optional)

---

## ⏱️ Response Expectations

### Initial Response:

* Within **3–7 business days**

### Status Updates:

* Provided when investigation progresses

### Resolution:

* Critical vulnerabilities prioritized
* Security fixes released in supported versions only

---

## 🔐 Responsible Disclosure Guidelines

Please do **NOT**:

* Publicly disclose vulnerabilities before review
* Share weaponized exploit code without warning
* Abuse vulnerabilities on third-party systems
* Submit malicious pull requests

---

## ✔ Accepted Vulnerabilities May Include:

* Privilege escalation
* Unsafe registry modifications
* Remote code execution risks
* Script injection
* Dangerous installer behavior
* Security bypasses
* Unintended persistence mechanisms
* Broken sandbox integrations

---

## ❌ Out of Scope

The following are generally not considered security vulnerabilities:

* UI bugs
* Cosmetic issues
* Minor documentation errors
* Non-security performance regressions
* Unsupported third-party software issues

---

## ⚠️ Important Notice

Certain modules intentionally perform advanced system modifications for optimization or diagnostics.

These are **not vulnerabilities** when functioning as documented, but unintended unsafe behavior should always be reported.

---

## 📜 MIT License Reminder

This project is provided under the MIT License without warranty; however, security concerns are taken seriously and best-effort remediation will be provided for supported versions.

---

## 👤 Maintainer

**ReAlNoMo**
WindowsAcolyte Security Team

---

> 🛡️ Security is a shared responsibility.
> Please report issues responsibly to help improve WindowsAcolyte for everyone.
