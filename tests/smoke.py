#!/usr/bin/env python3
"""Smoke suite for the shipped app (index.html + app.min.js).

This is the seed of the repo's regression suite. The old browser suites in
/opt/data/projects/packdrop/tests targeted the retired single-file
TEST_index.html bed and are not usable here; this one runs against the real
shipped build.

Usage:
    # terminal 1:  python3 -m http.server 8905          (in the repo root)
    # terminal 2:  /opt/data/projects/packdrop/.venv/bin/python tests/smoke.py \
    #                  [http://127.0.0.1:8905/index.html?dev=1] [public-uuid]

Checks, in order:
  1. page boots with no console errors and no uncaught exceptions
  2. signed-out visitor gets the gate; email/password inputs are labeled;
     the unofficial/non-commercial footer is inside the viewport at 1280x800
  3. a #p/<uuid> link pasted mid-session lifts the gate and shows the public
     card; the back button returns the visitor to the gate on the landing tab
  4. the language toggle switches the gate copy to French and back
"""
import os
import sys
import time

from playwright.sync_api import sync_playwright

CHROME = os.environ.get("PD_CHROME", "/opt/hermes/tools/chromium-1254/chrome-linux64/chrome")
URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8905/index.html?dev=1"
PUBLIC_ID = sys.argv[2] if len(sys.argv) > 2 else "7698374a-d686-4ce9-a67d-eb47a4affc94"

fails = []


def check(name, ok, detail=""):
    print(("ok   " if ok else "FAIL ") + name + ((" — " + str(detail)) if detail and not ok else ""))
    if not ok:
        fails.append(name)


def main():
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=CHROME, args=["--no-sandbox"])
        page = browser.new_page(viewport={"width": 1280, "height": 800})
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)

        page.goto(URL + "&smoke=1", wait_until="domcontentloaded")
        page.wait_for_timeout(3000)
        skip = page.query_selector("#pd-intro-skip")
        if skip:
            skip.click()
            page.wait_for_timeout(400)

        # 1. clean boot
        check("boot: no console errors / page errors", not errors, errors[:3])

        # 2. gate
        state = page.evaluate(
            """() => ({
                gate: document.getElementById('auth-screen').classList.contains('active'),
                emailLabel: document.getElementById('auth-email').getAttribute('aria-label'),
                pwLabel: document.getElementById('auth-password').getAttribute('aria-label'),
                legal: (() => { const p = document.querySelector('#auth-screen .auth-legal');
                                if (!p) return null; const r = p.getBoundingClientRect();
                                return {text: p.textContent.slice(0, 24), top: r.top, bottom: r.bottom}; })(),
                vh: innerHeight
            })"""
        )
        check("gate: active for a signed-out visitor", state["gate"])
        check("gate: email + password inputs are labeled", bool(state["emailLabel"]) and bool(state["pwLabel"]),
              state)
        legal = state["legal"]
        check("gate: legal footer present and inside the viewport",
              bool(legal) and legal["bottom"] <= state["vh"] and legal["top"] >= 0, legal)

        # 3. shared link mid-session
        page.evaluate(f"location.hash = '#p/{PUBLIC_ID}'")
        page.wait_for_timeout(2200)
        st = page.evaluate(
            """() => ({
                gate: document.getElementById('auth-screen').classList.contains('active'),
                pub: document.getElementById('public-screen').classList.contains('active')
            })"""
        )
        check("shared link: gate lifted and public card shown", (not st["gate"]) and st["pub"], st)
        page.evaluate("document.getElementById('pub-back').click()")
        page.wait_for_timeout(1200)
        st = page.evaluate(
            """() => ({
                gate: document.getElementById('auth-screen').classList.contains('active'),
                pub: document.getElementById('public-screen').classList.contains('active'),
                hash: location.hash,
                screens: [...document.querySelectorAll('.screen.active')].map(s => s.id)
            })"""
        )
        check("shared link: back returns visitor to the gate on the landing tab",
              st["gate"] and (not st["pub"]) and st["hash"] == "", st)

        # 4. language toggle
        page.evaluate("document.getElementById('ui-lang-btn').click()")
        page.wait_for_timeout(900)
        lang = page.evaluate("document.documentElement.lang")
        fr = page.evaluate("document.getElementById('auth-tagline').textContent")
        page.evaluate("document.getElementById('ui-lang-btn').click()")
        page.wait_for_timeout(900)
        lang2 = page.evaluate("document.documentElement.lang")
        check("i18n: toggle switches to French and back", lang == "fr" and lang2 == "en" and "collection" in fr.lower(),
              (lang, lang2, fr))

        check("no console errors after the whole run", not errors, errors[:3])
        browser.close()

    print(("SMOKE PASS" if not fails else "SMOKE FAIL: " + ", ".join(fails)))
    sys.exit(0 if not fails else 1)


if __name__ == "__main__":
    main()
