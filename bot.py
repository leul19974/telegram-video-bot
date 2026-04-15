import os
import asyncio
import logging
from urllib.parse import urlparse

import yt_dlp
from telegram import Update
from telegram.ext import Application, CommandHandler, MessageHandler, filters, ContextTypes

# ------------------------------
# Logging
# ------------------------------
logging.basicConfig(
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    level=logging.INFO
)
logger = logging.getLogger(__name__)

# ------------------------------
# Telegram token
# ------------------------------
TOKEN = os.getenv("TELEGRAM_BOT_TOKEN")

# ------------------------------
# Download directory & cookies
# ------------------------------
DOWNLOAD_DIR = "downloads"
os.makedirs(DOWNLOAD_DIR, exist_ok=True)

COOKIES_FILE = "cookies.txt"  # Optional for Instagram/X private posts

# ------------------------------
# Allowed domains (whitelist)
# ------------------------------
ALLOWED_DOMAINS = {
    "tiktok.com",
    "www.tiktok.com",
    "vm.tiktok.com",
    "instagram.com",
    "www.instagram.com",
    "reddit.com",
    "www.reddit.com",
    "v.redd.it",
    "twitter.com",
    "www.twitter.com",
    "x.com",
    "www.x.com",
    "youtube.com",
    "www.youtube.com",
    "m.youtube.com",
    "youtu.be",
}

# ------------------------------
# /start command
# ------------------------------
async def start(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text(
        "Send me a TikTok, Instagram, Reddit, X/Twitter, or YouTube link (max 50MB)."
    )

# ------------------------------
# URL validation
# ------------------------------
def is_allowed_url(url: str) -> bool:
    """Validate that the URL uses HTTP(S) and belongs to an allowed domain."""
    try:
        parsed = urlparse(url)
    except Exception:
        return False

    if parsed.scheme not in ("http", "https"):
        return False

    hostname = parsed.hostname
    if not hostname:
        return False

    return any(
        hostname == domain or hostname.endswith("." + domain)
        for domain in ALLOWED_DOMAINS
    )

# ------------------------------
# Path traversal guard
# ------------------------------
def safe_downloaded_path(file_path: str) -> str | None:
    """Ensure the resolved path is inside DOWNLOAD_DIR to prevent path traversal."""
    abs_download_dir = os.path.realpath(DOWNLOAD_DIR)
    abs_file_path = os.path.realpath(file_path)
    if not abs_file_path.startswith(abs_download_dir + os.sep):
        logger.warning("Path traversal attempt blocked")
        return None
    return abs_file_path

# ------------------------------
# Blocking download using yt-dlp
# ------------------------------
def download_video_blocking(url: str, file_path: str) -> str:
    """Download video using yt-dlp and return the downloaded file path"""
    ydl_opts = {
        "outtmpl": file_path,
        "format": "mp4[filesize<50M]/best[filesize<50M]",
        "noplaylist": True,
        "quiet": True,
    }

    if os.path.exists(COOKIES_FILE):
        ydl_opts["cookiefile"] = COOKIES_FILE

    try:
        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            info = ydl.extract_info(url, download=True)
            if "requested_downloads" in info:
                return info["requested_downloads"][0]["filepath"]
            return ydl.prepare_filename(info)
    except Exception as e:
        logger.error(f"Download error: {e}")
        return None

# ------------------------------
# Async wrapper for download
# ------------------------------
async def download_video(url: str, file_path: str) -> str:
    return await asyncio.to_thread(download_video_blocking, url, file_path)

# ------------------------------
# Handle incoming messages
# ------------------------------
async def handle_message(update: Update, context: ContextTypes.DEFAULT_TYPE):
    url = update.message.text.strip()

    if not is_allowed_url(url):
        await update.message.reply_text("❌ Not a supported link.")
        return

    file_template = os.path.join(DOWNLOAD_DIR, "%(title).50s.%(ext)s")
    await update.message.reply_text("⏳ Downloading video...")

    downloaded_file = await download_video(url, file_template)

    if not downloaded_file or not os.path.exists(downloaded_file):
        await update.message.reply_text("❌ Failed to download. Maybe >50MB or unsupported.")
        return

    # Guard against path traversal in the filename returned by yt-dlp
    safe_path = safe_downloaded_path(downloaded_file)
    if safe_path is None:
        await update.message.reply_text("❌ Download failed (invalid file path).")
        return

    try:
        with open(safe_path, "rb") as f:
            await update.message.reply_video(video=f)
        await update.message.reply_text("✅ Sent! File will be deleted in 10 minutes.")
        asyncio.create_task(delete_file_later(safe_path, 600))
    except Exception as e:
        logger.error(f"Send error: {e}")
        await update.message.reply_text("❌ Error sending video.")
        if os.path.exists(safe_path):
            os.remove(safe_path)

# ------------------------------
# Delete file after delay
# ------------------------------
async def delete_file_later(file_path: str, delay: int):
    await asyncio.sleep(delay)
    if os.path.exists(file_path):
        os.remove(file_path)
        logger.info(f"Deleted file: {file_path}")

# ------------------------------
# Main bot
# ------------------------------
def main():
    if not TOKEN:
        logger.error("Telegram token not set! Set TELEGRAM_BOT_TOKEN environment variable.")
        return

    app = Application.builder().token(TOKEN).build()
    app.add_handler(CommandHandler("start", start))
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_message))

    logger.info("Bot started!")
    app.run_polling()

# ------------------------------
# Run bot
# ------------------------------
if __name__ == "__main__":
    main()
