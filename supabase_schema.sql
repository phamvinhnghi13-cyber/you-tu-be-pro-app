-- =====================================================================
-- FULL CSDL ONLINE: YOUTUBE PRO VN v4.0 (POSTGRESQL / SUPABASE)
-- Gồm 12 bảng chuẩn hóa + Index + Trigger + 4 hàm RPC đồng bộ siêu tốc
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Bảng tài khoản người dùng (Đăng ký / Đăng nhập / Đa tài khoản)
CREATE TABLE IF NOT EXISTS app_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username TEXT NOT NULL UNIQUE,
  contact TEXT DEFAULT '',
  password_hash TEXT NOT NULL,
  display_name TEXT NOT NULL DEFAULT 'Người dùng',
  handle TEXT GENERATED ALWAYS AS ('@' || username) STORED,
  avatar_color TEXT NOT NULL DEFAULT '#7e57c2',
  is_premium BOOLEAN NOT NULL DEFAULT TRUE,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_login_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Bảng lịch sử xem & tiến độ giây đang xem dở
CREATE TABLE IF NOT EXISTS watch_history (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  video_id TEXT NOT NULL,
  title TEXT NOT NULL,
  channel_name TEXT NOT NULL DEFAULT 'YouTube',
  channel_avatar TEXT DEFAULT '',
  thumbnail TEXT DEFAULT '',
  duration INT NOT NULL DEFAULT 0,
  views BIGINT DEFAULT NULL,
  uploaded TEXT DEFAULT '',
  is_short BOOLEAN NOT NULL DEFAULT FALSE,
  progress_sec INT NOT NULL DEFAULT 0,
  watched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, video_id)
);

-- 3. Bảng kênh / ca sĩ đã đăng ký
CREATE TABLE IF NOT EXISTS subscriptions (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  channel_name TEXT NOT NULL,
  channel_handle TEXT DEFAULT '',
  channel_avatar TEXT DEFAULT '',
  notify_mode TEXT NOT NULL DEFAULT 'all' CHECK (notify_mode IN ('all', 'personalized', 'none')),
  subscribed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, channel_name)
);

-- 4. Bảng thư viện đã lưu (Watch later / Video đã thích / Video Shorts đã lưu)
CREATE TABLE IF NOT EXISTS saved_videos (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  list_type TEXT NOT NULL CHECK (list_type IN ('liked', 'watch_later', 'saved_short')),
  video_id TEXT NOT NULL,
  title TEXT NOT NULL,
  channel_name TEXT NOT NULL DEFAULT 'YouTube',
  channel_avatar TEXT DEFAULT '',
  thumbnail TEXT DEFAULT '',
  duration INT NOT NULL DEFAULT 0,
  views BIGINT DEFAULT NULL,
  uploaded TEXT DEFAULT '',
  saved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, list_type, video_id)
);

-- 5. Bảng danh sách phát cá nhân (Playlists)
CREATE TABLE IF NOT EXISTS playlists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  privacy TEXT NOT NULL DEFAULT 'private' CHECK (privacy IN ('private', 'public')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS playlist_items (
  id BIGSERIAL PRIMARY KEY,
  playlist_id UUID NOT NULL REFERENCES playlists(id) ON DELETE CASCADE,
  video_id TEXT NOT NULL,
  title TEXT NOT NULL,
  channel_name TEXT NOT NULL DEFAULT 'YouTube',
  thumbnail TEXT DEFAULT '',
  duration INT NOT NULL DEFAULT 0,
  position INT NOT NULL DEFAULT 0,
  added_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (playlist_id, video_id)
);

-- 6. Bảng nội dung tải xuống (Phát trong nền & nội dung tải xuống)
CREATE TABLE IF NOT EXISTS offline_downloads (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  video_id TEXT NOT NULL,
  title TEXT NOT NULL,
  channel_name TEXT NOT NULL DEFAULT 'YouTube',
  thumbnail TEXT DEFAULT '',
  duration INT NOT NULL DEFAULT 0,
  quality TEXT NOT NULL DEFAULT '720p',
  audio_only BOOLEAN NOT NULL DEFAULT FALSE,
  status TEXT NOT NULL DEFAULT 'saved' CHECK (status IN ('queued', 'saved', 'removed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, video_id)
);

-- 7. Bảng lịch sử tìm kiếm (Giọng nói vi-VN & Văn bản)
CREATE TABLE IF NOT EXISTS search_history (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  keyword TEXT NOT NULL,
  is_voice BOOLEAN NOT NULL DEFAULT FALSE,
  searched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, keyword)
);

-- 8. Bảng cài đặt toàn diện (Khớp 100% màn hình Cài đặt YouTube)
CREATE TABLE IF NOT EXISTS user_settings (
  user_id UUID PRIMARY KEY REFERENCES app_users(id) ON DELETE CASCADE,
  theme TEXT NOT NULL DEFAULT 'light' CHECK (theme IN ('light', 'dark')),
  language TEXT NOT NULL DEFAULT 'vi',
  notify_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  watch_time_reminder_min INT NOT NULL DEFAULT 0,
  incognito_mode BOOLEAN NOT NULL DEFAULT FALSE,
  adblock_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  sponsorblock_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  bass_boost BOOLEAN NOT NULL DEFAULT FALSE,
  pocket_lock BOOLEAN NOT NULL DEFAULT FALSE,
  player_mode TEXT NOT NULL DEFAULT 'auto' CHECK (player_mode IN ('auto', 'native', 'yt_iframe')),
  video_quality TEXT NOT NULL DEFAULT 'auto',
  autoplay BOOLEAN NOT NULL DEFAULT TRUE,
  seek_seconds INT NOT NULL DEFAULT 10,
  playback_speed NUMERIC(3,2) NOT NULL DEFAULT 1.00,
  captions_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  captions_lang TEXT NOT NULL DEFAULT 'vi',
  data_saver BOOLEAN NOT NULL DEFAULT FALSE,
  bg_play BOOLEAN NOT NULL DEFAULT TRUE,
  download_quality TEXT NOT NULL DEFAULT '720p',
  download_wifi_only BOOLEAN NOT NULL DEFAULT TRUE,
  live_chat_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  accessibility_controls BOOLEAN NOT NULL DEFAULT FALSE,
  youtube_api_key TEXT DEFAULT '',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. Bảng quản lý thời gian xem theo ngày
CREATE TABLE IF NOT EXISTS watch_time_logs (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  watch_date DATE NOT NULL DEFAULT CURRENT_DATE,
  total_seconds INT NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, watch_date)
);

-- 10. Bảng liên kết thiết bị TV (Mục "Xem trên TV")
CREATE TABLE IF NOT EXISTS tv_devices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  device_name TEXT NOT NULL DEFAULT 'Smart TV',
  tv_code TEXT NOT NULL,
  current_video_id TEXT DEFAULT '',
  linked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, tv_code)
);

-- 11. Bảng thông báo
CREATE TABLE IF NOT EXISTS user_notifications (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT DEFAULT '',
  video_id TEXT DEFAULT '',
  thumbnail TEXT DEFAULT '',
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. Bảng ý kiến phản hồi
CREATE TABLE IF NOT EXISTS user_feedback (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES app_users(id) ON DELETE SET NULL,
  username TEXT DEFAULT 'guest',
  category TEXT NOT NULL DEFAULT 'general',
  message TEXT NOT NULL,
  app_version TEXT DEFAULT 'v4.0',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Chỉ mục tăng tốc truy vấn
CREATE INDEX IF NOT EXISTS idx_users_username ON app_users(username);
CREATE INDEX IF NOT EXISTS idx_history_user_time ON watch_history(user_id, watched_at DESC);
CREATE INDEX IF NOT EXISTS idx_subs_user ON subscriptions(user_id, subscribed_at DESC);
CREATE INDEX IF NOT EXISTS idx_saved_user_type ON saved_videos(user_id, list_type, saved_at DESC);
CREATE INDEX IF NOT EXISTS idx_playlists_user ON playlists(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_downloads_user ON offline_downloads(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_search_user ON search_history(user_id, searched_at DESC);
CREATE INDEX IF NOT EXISTS idx_watch_time_user ON watch_time_logs(user_id, watch_date DESC);
CREATE INDEX IF NOT EXISTS idx_notif_user ON user_notifications(user_id, is_read, created_at DESC);

-- Trigger cập nhật updated_at
CREATE OR REPLACE FUNCTION fn_touch_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_settings_updated_at ON user_settings;
CREATE TRIGGER trg_settings_updated_at
  BEFORE UPDATE ON user_settings
  FOR EACH ROW EXECUTE FUNCTION fn_touch_updated_at();

DROP TRIGGER IF EXISTS trg_playlists_updated_at ON playlists;
CREATE TRIGGER trg_playlists_updated_at
  BEFORE UPDATE ON playlists
  FOR EACH ROW EXECUTE FUNCTION fn_touch_updated_at();

-- RPC 1: Đăng ký tài khoản + tự tạo cấu hình & thông báo chào mừng
CREATE OR REPLACE FUNCTION fn_register_user(
  p_username TEXT,
  p_password_hash TEXT,
  p_display_name TEXT,
  p_contact TEXT DEFAULT '',
  p_avatar_color TEXT DEFAULT '#7e57c2'
)
RETURNS JSONB LANGUAGE plpgsql AS $$
DECLARE
  v_clean_user TEXT;
  v_user app_users%ROWTYPE;
BEGIN
  v_clean_user := LOWER(TRIM(p_username));
  IF LENGTH(v_clean_user) < 3 THEN
    RAISE EXCEPTION 'Tên đăng nhập phải từ 3 ký tự trở lên';
  END IF;

  INSERT INTO app_users (username, contact, password_hash, display_name, avatar_color)
  VALUES (v_clean_user, COALESCE(TRIM(p_contact), ''), p_password_hash, COALESCE(NULLIF(TRIM(p_display_name), ''), v_clean_user), COALESCE(NULLIF(p_avatar_color, ''), '#7e57c2'))
  RETURNING * INTO v_user;

  INSERT INTO user_settings (user_id) VALUES (v_user.id) ON CONFLICT DO NOTHING;
  INSERT INTO user_notifications (user_id, title, body)
  VALUES (v_user.id, 'Chào mừng đến với YouTube Pro VN v4!', 'Tài khoản của bạn đã sẵn sàng đồng bộ lịch sử, nhạc thích và cài đặt trên mọi thiết bị.');

  RETURN to_jsonb(v_user);
END;
$$;

-- RPC 2: Đăng nhập kiểm tra mật khẩu & cập nhật last_login_at
CREATE OR REPLACE FUNCTION fn_login_user(
  p_login TEXT,
  p_password_hash TEXT
)
RETURNS JSONB LANGUAGE plpgsql AS $$
DECLARE
  v_clean TEXT;
  v_user app_users%ROWTYPE;
BEGIN
  v_clean := LOWER(TRIM(p_login));
  SELECT * INTO v_user
  FROM app_users
  WHERE (username = v_clean OR LOWER(contact) = v_clean) AND is_active = TRUE
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tài khoản không tồn tại';
  END IF;
  IF v_user.password_hash <> p_password_hash THEN
    RAISE EXCEPTION 'Mật khẩu không chính xác';
  END IF;

  UPDATE app_users SET last_login_at = NOW() WHERE id = v_user.id RETURNING * INTO v_user;
  RETURN to_jsonb(v_user);
END;
$$;

-- RPC 3: Tải trọn bộ dữ liệu tài khoản chỉ bằng 1 lệnh gọi API
CREATE OR REPLACE FUNCTION fn_get_full_user_bundle(p_user_id UUID)
RETURNS JSONB LANGUAGE plpgsql AS $$
BEGIN
  RETURN jsonb_build_object(
    'settings', COALESCE((SELECT to_jsonb(s) FROM user_settings s WHERE s.user_id = p_user_id), '{}'::jsonb),
    'watch_history', COALESCE((SELECT jsonb_agg(h ORDER BY h.watched_at DESC) FROM (SELECT * FROM watch_history WHERE user_id = p_user_id ORDER BY watched_at DESC LIMIT 100) h), '[]'::jsonb),
    'subscriptions', COALESCE((SELECT jsonb_agg(sub ORDER BY sub.subscribed_at DESC) FROM subscriptions sub WHERE sub.user_id = p_user_id), '[]'::jsonb),
    'saved_videos', COALESCE((SELECT jsonb_agg(sv ORDER BY sv.saved_at DESC) FROM saved_videos sv WHERE sv.user_id = p_user_id), '[]'::jsonb),
    'offline_downloads', COALESCE((SELECT jsonb_agg(dl ORDER BY dl.created_at DESC) FROM offline_downloads dl WHERE dl.user_id = p_user_id AND dl.status <> 'removed'), '[]'::jsonb),
    'search_history', COALESCE((SELECT jsonb_agg(sh ORDER BY sh.searched_at DESC) FROM (SELECT * FROM search_history WHERE user_id = p_user_id ORDER BY searched_at DESC LIMIT 30) sh), '[]'::jsonb),
    'watch_time_7d', COALESCE((SELECT jsonb_agg(wt ORDER BY wt.watch_date DESC) FROM (SELECT watch_date, total_seconds FROM watch_time_logs WHERE user_id = p_user_id AND watch_date >= CURRENT_DATE - INTERVAL '7 days') wt), '[]'::jsonb),
    'tv_devices', COALESCE((SELECT jsonb_agg(tv ORDER BY tv.linked_at DESC) FROM tv_devices tv WHERE tv.user_id = p_user_id), '[]'::jsonb),
    'notifications', COALESCE((SELECT jsonb_agg(n ORDER BY n.created_at DESC) FROM (SELECT * FROM user_notifications WHERE user_id = p_user_id ORDER BY created_at DESC LIMIT 20) n), '[]'::jsonb)
  );
END;
$$;

-- RPC 4: Cộng dồn thời gian xem mỗi ngày
CREATE OR REPLACE FUNCTION fn_track_watch_time(p_user_id UUID, p_seconds INT)
RETURNS INT LANGUAGE plpgsql AS $$
DECLARE
  v_total INT;
BEGIN
  IF p_seconds <= 0 THEN RETURN 0; END IF;
  INSERT INTO watch_time_logs (user_id, watch_date, total_seconds, updated_at)
  VALUES (p_user_id, CURRENT_DATE, p_seconds, NOW())
  ON CONFLICT (user_id, watch_date)
  DO UPDATE SET total_seconds = watch_time_logs.total_seconds + EXCLUDED.total_seconds, updated_at = NOW()
  RETURNING total_seconds INTO v_total;
  RETURN v_total;
END;
$$;

-- Cấp quyền truy cập REST API & RPC
ALTER TABLE app_users DISABLE ROW LEVEL SECURITY;
ALTER TABLE watch_history DISABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions DISABLE ROW LEVEL SECURITY;
ALTER TABLE saved_videos DISABLE ROW LEVEL SECURITY;
ALTER TABLE playlists DISABLE ROW LEVEL SECURITY;
ALTER TABLE playlist_items DISABLE ROW LEVEL SECURITY;
ALTER TABLE offline_downloads DISABLE ROW LEVEL SECURITY;
ALTER TABLE search_history DISABLE ROW LEVEL SECURITY;
ALTER TABLE user_settings DISABLE ROW LEVEL SECURITY;
ALTER TABLE watch_time_logs DISABLE ROW LEVEL SECURITY;
ALTER TABLE tv_devices DISABLE ROW LEVEL SECURITY;
ALTER TABLE user_notifications DISABLE ROW LEVEL SECURITY;
ALTER TABLE user_feedback DISABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;
