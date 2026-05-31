import logging
import smtplib
from datetime import datetime, timezone
from email.mime.text import MIMEText

from app.config import settings

logger = logging.getLogger(__name__)


def send_new_user_notification(username: str, total_users: int) -> None:
    """Notify admin by email when a new user registers. Skips silently if SMTP not configured."""
    to_addr = settings.notify_admin_email.strip()
    if not to_addr:
        logger.info("New user %s (total %d); NOTIFY_ADMIN_EMAIL not set", username, total_users)
        return
    if not settings.smtp_host.strip():
        logger.info("New user %s (total %d); SMTP_HOST not set", username, total_users)
        return

    now = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    subject = f"[TAF-METAR] 新用户注册：{username}"
    body = (
        f"有新用户注册了 TAF/METAR App。\n\n"
        f"用户名：{username}\n"
        f"注册时间：{now}\n"
        f"当前注册用户总数：{total_users}\n"
    )
    from_addr = settings.smtp_from.strip() or settings.smtp_user.strip() or to_addr
    msg = MIMEText(body, "plain", "utf-8")
    msg["Subject"] = subject
    msg["From"] = from_addr
    msg["To"] = to_addr

    try:
        if settings.smtp_use_ssl:
            client = smtplib.SMTP_SSL(settings.smtp_host, settings.smtp_port, timeout=30)
        else:
            client = smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=30)
        with client as smtp:
            if settings.smtp_use_tls and not settings.smtp_use_ssl:
                smtp.starttls()
            if settings.smtp_user.strip():
                smtp.login(settings.smtp_user, settings.smtp_password)
            smtp.sendmail(from_addr, [to_addr], msg.as_string())
        logger.info("Sent new-user notification for %s to %s", username, to_addr)
    except Exception:
        logger.exception("Failed to send new-user notification for %s", username)
