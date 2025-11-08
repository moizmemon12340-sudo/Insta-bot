import asyncio
import os
import re
import tempfile
from functools import partial
from yt_dlp import YoutubeDL
from telegram import Update
from telegram.ext import ApplicationBuilder, MessageHandler, CommandHandler, ContextTypes, filters

"8469120638:AAEekycKfBfshOafN9oB7WM91P7VpTmkDpU"  # <-- leave this as-is

INSTAGRAM_REGEX = re.compile(r"(https?://(www\.)?instagram\.com/[^\s]+|https?://(www\.)?instagr\.am/[^\s]+)")

YDL_OPTS = {
    "format": "bestvideo+bestaudio/best",
    "outtmpl": "%(title)s.%(ext)s",
    "noplaylist": True,
    "quiet": True,
    "no_warnings": True,
}

def is_instagram_url(text: str) -> bool:
    return bool(INSTAGRAM_REGEX.search(text))

def download_instagram_video(url: str, target_path: str) -> str:
    opts = YDL_OPTS.copy()
    opts["outtmpl"] = target_path
    with YoutubeDL(opts) as ydl:
        info = ydl.extract_info(url, download=True)
        filename = ydl.prepare_filename(info)
        if os.path.exists(filename):
            return filename
        alt = os.path.splitext(filename)[0] + ".mp4"
        return alt if os.path.exists(alt) else filename

async def handle_start(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text("👋 Bot ready hai! Instagram ka public link bhejo (reel/post).")

async def handle_message(update: Update, context: ContextTypes.DEFAULT_TYPE):
    text = (update.message.text or "").strip()
    if not is_instagram_url(text):
        await update.message.reply_text("❌ Ye Instagram link nahi lag raha.")
        return

    msg = await update.message.reply_text("📥 Download kar raha hoon... thoda ruk jao.")
    loop = asyncio.get_event_loop()

    try:
        with tempfile.TemporaryDirectory() as tmpdir:
            safe_template = os.path.join(tmpdir, "%(id)s.%(ext)s")
            download_func = partial(download_instagram_video, text, safe_template)
            downloaded_path = await loop.run_in_executor(None, download_func)

            if not downloaded_path or not os.path.exists(downloaded_path):
                await msg.edit_text("⚠️ Download fail ho gaya. Shayad post private hai.")
                return

            await msg.edit_text("✅ Ho gaya! Ab bhej raha hoon...")
            with open(downloaded_path, "rb") as f:
                await context.bot.send_video(chat_id=update.effective_chat.id, video=f)

            await msg.delete()

    except Exception as e:
        await msg.edit_text(f"❌ Error: {e}")

def main():
    app = ApplicationBuilder().token(8469120638:AAEekycKfBfshOafN9oB7WM91P7VpTmkDpU).build()
    app.add_handler(CommandHandler("start", handle_start))
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_message))
    print("✅ Bot chaloo — Telegram open karo aur /start bhejo.")
    app.run_polling()

if __name__ == "__main__":
    main()
