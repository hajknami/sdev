"""Small Windows-safe dependency and browser check. No website is contacted."""
import sys
from ddgs import DDGS
from playwright.sync_api import sync_playwright

print("Web Python dependencies ready")
if "--imports-only" not in sys.argv:
    with sync_playwright() as playwright:
        with playwright.chromium.launch(headless=True) as browser:
            page = browser.new_page()
            page.goto("about:blank")
            assert page.url == "about:blank"
    print("Chromium launch OK")
