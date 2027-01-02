const FLOOT_AUTH_ORIGIN = "https://events-on-track.floot.app";
const SESSION_COOKIE = "floot_built_app_session";
const MAX_BODY_BYTES = 20_000;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type,X-EOT-Session",
  "Access-Control-Expose-Headers": "X-EOT-Session-Renewed",
  "Access-Control-Max-Age": "86400",
  "Vary": "Origin",
};

const json = (value, status = 200, renewed = null) => {
  const headers = {
    ...corsHeaders,
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
  };
  if (renewed) headers["X-EOT-Session-Renewed"] = renewed;
  return new Response(JSON.stringify(value), { status, headers });
};

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const now = () => new Date().toISOString();
const cleanText = (v, max = 200) => String(v ?? "").trim().slice(0, max);
const validId = (v) => /^[A-Za-z0-9._:-]{2,128}$/.test(String(v ?? ""));
const boolInt = (v) => v === true ? 1 : 0;
const parseJson = (value, fallback) => {
  try {
    const parsed = JSON.parse(value);
    return parsed ?? fallback;
  } catch {
    return fallback;
  }
};

async function readBody(request) {
  const len = Number(request.headers.get("content-length") || 0);
  if (len > MAX_BODY_BYTES) throw new HttpError(413, "Request body is too large.");
  const raw = await request.text();
  if (raw.length > MAX_BODY_BYTES) throw new HttpError(413, "Request body is too large.");
  if (!raw) return {};
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      throw new Error("Object expected");
    }
    return parsed;
  } catch {
    throw new HttpError(400, "Send a valid JSON object.");
  }
}

function extractRenewedSession(response) {
  const setCookie = response.headers.get("set-cookie") || "";
  const match = setCookie.match(new RegExp("(^|,\\s*)" + SESSION_COOKIE + "=([^;,\\s]+)"));
  return match?.[2] || null;
}

async function authenticate(request) {
  const token = cleanText(request.headers.get("X-EOT-Session"), 8192);
  if (!token || token.length < 40 || token.length > 8192) {
    throw new HttpError(401, "Sign in to your EOT account to continue.");
  }

  let response;
  try {
    response = await fetch(FLOAT_SESSION_URL, {
      method: "GET",
      headers: { Cookie: SESSION_COOKIE + "=" + encodeURIComponent(token) },
      redirect: "manual",
    });
  } catch {
    throw new HttpError(503, "EOT account verification is temporarily unavailable.");
  }
  if (response.status === 401 || response.status === 403) {
    throw new HttpError(401, "Your EOT session expired. Please sign in again.");
  }
  if (!response.ok) {
    throw new HttpError(503, "EOT could not verify your account session.");
  }

  let payload;
  try {
    payload = await response.json();
  } catch {
    throw new HttpError(503, "EOT returned an unreadable account response.");
  }
  const value = payload?.json && typeof payload.json === "object" ? payload.json : payload;
  const user = value?.user;
  const id = Number(user?.id);
  if (!Number.isSafeInteger(id) || id <= 0 || !cleanText(user?.email, 254)) {
    throw new HttpError(401, "EOT did not confirm an authenticated account.");
  }
  return {
    accountId: String(id),
    user: {
      id,
      email: cleanText(user.email, 254),
      displayName: cleanText(user.displayName, 80),
      avatarUrl: cleanText(user.avatarUrl, 2048),
      role: user.role === "admin" ? "admin" : "user",
    },
    renewedSession: extractRenewedSession(response),
  };
}

const FLOAT_SESSION_URL = FLOOT_AUTH_ORIGIN + "/_api/auth/session";

function defaultProfile(accountId, user) {
  return {
    account_id: accountId,
    display_name: user.displayName || "",
    public_handle: null,
    avatar_url: user.avatarUrl || "",
    cover_image_url: "",
    bio: "",
    city: "",
    favorite_genres_json: "[]",
    favorite_artists_json: "[]",
    profile_visibility: "private",
    show_city: 0,
    show_favorites: 0,
    show_achievements: 1,
    show_weekly_points: 0,
    created_at: null,
    updated_at: null,
  };
}

function presentProfile(row) {
  return {
    accountId: row.account_id,
    displayName: row.display_name || "",
    publicHandle: row.public_handle || "",
    avatarUrl: row.avatar_url || "",
    coverImageUrl: row.cover_image_url || "",
    bio: row.bio || "",
    city: row.city || "",
    favoriteGenres: parseJson(row.favorite_genres_json, []),
    favoriteArtists: parseJson(row.favorite_artists_json, []),
    profileVisibility: row.profile_visibility || "private",
    showCity: !!row.show_city,
    showFavorites: !!row.show_favorites,
    showAchievements: row.show_achievements !== 0,
    showWeeklyPoints: !!row.show_weekly_points,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

const DEFAULT_ACHIEVEMENT_SETTINGS = {
  themeKey: "midnight",
  accentKey: "purple",
  cardStyle: "showcase",
  showPoints: false,
  showWeeklyWins: true,
  showEarnedBadges: true,
  showStreak: false,
  featuredAchievementKey: "",
  pinnedAchievements: [],
};

function presentAchievementSettings(row) {
  if (!row) return { ...DEFAULT_ACHIEVEMENT_SETTINGS };
  return {
    themeKey: row.theme_key,
    accentKey: row.accent_key,
    cardStyle: row.card_style,
    showPoints: !!row.show_points,
    showWeeklyWins: !!row.show_weekly_wins,
    showEarnedBadges: !!row.show_earned_badges,
    showStreak: !!row.show_streak,
    featuredAchievementKey: row.featured_achievement_key || "",
    pinnedAchievements: parseJson(row.pinned_achievements_json, []),
  };
}

async function getProfile(env, accountId, user) {
  const row = await env.DB.prepare("SELECT * FROM user_profiles WHERE account_id=?")
    .bind(accountId).first();
  return presentProfile(row || defaultProfile(accountId, user));
}

function normaliseProfileInput(body, current, accountId, user) {
  const displayName = cleanText(body.displayName ?? current.displayName ?? user.displayName, 80);
  const handleInput = cleanText(body.publicHandle ?? current.publicHandle, 40).toLowerCase();
  const publicHandle = handleInput || null;
  if (publicHandle && !/^[a-z0-9_-]{3,30}$/.test(publicHandle)) {
    throw new HttpError(400, "Public handle must be 3–30 characters using letters, numbers, hyphens or underscores.");
  }

  const profileVisibility = (body.profileVisibility ?? current.profileVisibility) === "public" ? "public" : "private";
  if (profileVisibility === "public" && !publicHandle) {
    throw new HttpError(400, "Set a public handle before making your profile public.");
  }

  const bio = cleanText(body.bio ?? current.bio, 320);
  const city = cleanText(body.city ?? current.city, 80);
  const list = (input, oldValue) => {
    const source = input === undefined ? oldValue : input;
    if (!Array.isArray(source)) throw new HttpError(400, "Favourite lists must be arrays.");
    return [...new Set(source.map(x => cleanText(x, 80)).filter(Boolean))].slice(0, 12);
  };
  const favoriteGenres = list(body.favoriteGenres, current.favoriteGenres);
  const favoriteArtists = list(body.favoriteArtists, current.favoriteArtists);

  const checkedUrl = (input, oldValue, field) => {
    const value = cleanText(input ?? oldValue, 2048);
    if (!value) return "";
    let parsed;
    try { parsed = new URL(value); } catch { throw new HttpError(400, field + " must be a valid HTTPS URL."); }
    if (parsed.protocol !== "https:") throw new HttpError(400, field + " must use HTTPS.");
    return value;
  };

  const showCity = body.showCity === undefined ? !!current.showCity : body.showCity === true;
  const showFavorites = body.showFavorites === undefined ? !!current.showFavorites : body.showFavorites === true;
  const showAchievements = body.showAchievements === undefined ? current.showAchievements !== false : body.showAchievements === true;
  const showWeeklyPoints = (body.showWeeklyPoints === undefined ? !!current.showWeeklyPoints : body.showWeeklyPoints === true) && profileVisibility === "public";

  return {
    accountId,
    displayName,
    publicHandle,
    avatarUrl: checkedUrl(body.avatarUrl, current.avatarUrl || user.avatarUrl, "Avatar URL"),
    coverImageUrl: checkedUrl(body.coverImageUrl, current.coverImageUrl, "Cover image URL"),
    bio,
    city,
    favoriteGenres,
    favoriteArtists,
    profileVisibility,
    showCity,
    showFavorites,
    showAchievements,
    showWeeklyPoints,
  };
}

async function saveProfile(env, account, body) {
  const current = await getProfile(env, account.accountId, account.user);
  const p = normaliseProfileInput(body, current, account.accountId, account.user);
  if (p.publicHandle) {
    const collision = await env.DB.prepare(
      "SELECT account_id FROM user_profiles WHERE lower(public_handle)=? AND account_id<>?"
    ).bind(p.publicHandle, account.accountId).first();
    if (collision) throw new HttpError(409, "That public handle is already in use.");
  }
  const existing = await env.DB.prepare("SELECT created_at FROM user_profiles WHERE account_id=?")
    .bind(account.accountId).first();
  const t = now();
  const created = existing?.created_at || t;

  await env.DB.prepare(
    "INSERT INTO user_profiles(account_id,display_name,public_handle,avatar_url,cover_image_url,bio,city,favorite_genres_json,favorite_artists_json,profile_visibility,show_city,show_favorites,show_achievements,show_weekly_points,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) " +
    "ON CONFLICT(account_id) DO UPDATE SET display_name=excluded.display_name,public_handle=excluded.public_handle,avatar_url=excluded.avatar_url,cover_image_url=excluded.cover_image_url,bio=excluded.bio,city=excluded.city,favorite_genres_json=excluded.favorite_genres_json,favorite_artists_json=excluded.favorite_artists_json,profile_visibility=excluded.profile_visibility,show_city=excluded.show_city,show_favorites=excluded.show_favorites,show_achievements=excluded.show_achievements,show_weekly_points=excluded.show_weekly_points,updated_at=excluded.updated_at"
  ).bind(
    p.accountId,p.displayName,p.publicHandle,p.avatarUrl,p.coverImageUrl,p.bio,p.city,
    JSON.stringify(p.favoriteGenres),JSON.stringify(p.favoriteArtists),p.profileVisibility,
    boolInt(p.showCity),boolInt(p.showFavorites),boolInt(p.showAchievements),boolInt(p.showWeeklyPoints),
    created,t
  ).run();

  const participant = await env.DB.prepare("SELECT id FROM achievement_participants WHERE id=?")
    .bind(account.accountId).first();
  if (participant && p.displayName) {
    await env.DB.prepare("UPDATE achievement_participants SET display_name=?,public_opt_in=?,updated_at=? WHERE id=?")
      .bind(p.displayName, boolInt(p.showWeeklyPoints), t, account.accountId).run();
  }

  return await getProfile(env, account.accountId, account.user);
}

async function getAchievementSettings(env, accountId) {
  const row = await env.DB.prepare("SELECT * FROM achievement_profile_settings WHERE account_id=?")
    .bind(accountId).first();
  return presentAchievementSettings(row);
}

async function saveAchievementSettings(env, accountId, body, profile) {
  const current = await getAchievementSettings(env, accountId);
  const merged = { ...current, ...body };
  const allowed = {
    themeKey: ["midnight","neon_purple","silver","festival","gold"],
    accentKey: ["purple","silver","cyan","magenta","gold"],
    cardStyle: ["showcase","grid","minimal"],
  };
  for (const [field, values] of Object.entries(allowed)) {
    if (!values.includes(merged[field])) throw new HttpError(400, "Choose a supported achievement profile " + field + ".");
  }
  const pinned = Array.isArray(merged.pinnedAchievements)
    ? [...new Set(merged.pinnedAchievements.map(x => cleanText(x, 100)).filter(Boolean))].slice(0, 3)
    : [];
  const featured = cleanText(merged.featuredAchievementKey, 100);
  const showPoints = merged.showPoints === true && profile.showWeeklyPoints;
  const showWins = merged.showWeeklyWins !== false;
  const showBadges = merged.showEarnedBadges !== false;
  const showStreak = merged.showStreak === true;
  const existing = await env.DB.prepare("SELECT created_at FROM achievement_profile_settings WHERE account_id=?")
    .bind(accountId).first();
  const t = now();
  const created = existing?.created_at || t;

  await env.DB.prepare(
    "INSERT INTO achievement_profile_settings(account_id,theme_key,accent_key,card_style,show_points,show_weekly_wins,show_earned_badges,show_streak,featured_achievement_key,pinned_achievements_json,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?) " +
    "ON CONFLICT(account_id) DO UPDATE SET theme_key=excluded.theme_key,accent_key=excluded.accent_key,card_style=excluded.card_style,show_points=excluded.show_points,show_weekly_wins=excluded.show_weekly_wins,show_earned_badges=excluded.show_earned_badges,show_streak=excluded.show_streak,featured_achievement_key=excluded.featured_achievement_key,pinned_achievements_json=excluded.pinned_achievements_json,updated_at=excluded.updated_at"
  ).bind(
    accountId,merged.themeKey,merged.accentKey,merged.cardStyle,boolInt(showPoints),
    boolInt(showWins),boolInt(showBadges),boolInt(showStreak),featured,JSON.stringify(pinned),created,t
  ).run();
  return await getAchievementSettings(env, accountId);
}

function weekStartUtc() {
  const d = new Date();
  const day = d.getUTCDay();
  const shift = day === 0 ? 6 : day - 1;
  d.setUTCDate(d.getUTCDate() - shift);
  return d.toISOString().slice(0, 10);
}

async function getPoints(env, accountId) {
  let participant = await env.DB.prepare("SELECT id,display_name FROM achievement_participants WHERE id=?")
    .bind(accountId).first();
  if (!participant) {
    const linked = await env.DB.prepare("SELECT participant_id FROM achievement_account_links WHERE account_id=?")
      .bind(accountId).first();
    if (linked) {
      participant = await env.DB.prepare("SELECT id,display_name FROM achievement_participants WHERE id=?")
        .bind(linked.participant_id).first();
    }
  }
  if (!participant) {
    return { linked: false, totalPoints: 0, weeklyPoints: 0, weekStart: weekStartUtc() };
  }
  const [total, weekly] = await Promise.all([
    env.DB.prepare("SELECT COALESCE(SUM(points),0) AS total FROM achievement_points_ledger WHERE participant_id=?")
      .bind(participant.id).first(),
    env.DB.prepare("SELECT COALESCE(SUM(points),0) AS total FROM achievement_points_ledger WHERE participant_id=? AND week_start=?")
      .bind(participant.id, weekStartUtc()).first(),
  ]);
  return {
    linked: true,
    participantId: participant.id,
    displayName: participant.display_name,
    totalPoints: Number(total?.total || 0),
    weeklyPoints: Number(weekly?.total || 0),
    weekStart: weekStartUtc(),
  };
}

async function getAccountSnapshot(env, account) {
  const [profile, settings, saved, followed, points] = await Promise.all([
    getProfile(env, account.accountId, account.user),
    getAchievementSettings(env, account.accountId),
    env.DB.prepare("SELECT event_id,created_at FROM user_saved_events WHERE account_id=? ORDER BY created_at DESC")
      .bind(account.accountId).all(),
    env.DB.prepare("SELECT artist_id,created_at FROM user_artist_follows WHERE account_id=? ORDER BY created_at DESC")
      .bind(account.accountId).all(),
    getPoints(env, account.accountId),
  ]);
  return {
    user: account.user,
    profile,
    achievementSettings: settings,
    savedEventIds: (saved.results || []).map(row => row.id),
    savedEvents: saved.results || [],
    followedArtistIds: (followed.results || []).map(row => row.artist_id),
    points,
  };
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;
    const method = request.method.toUpperCase();

    if (method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeaders });
    if (path === "/health" && method === "GET") return json({ ok: true, service: "EOT native account API", version: 1 });

    try {
      if (!env.DB) throw new HttpError(503, "The EOT account database is unavailable.");
      const account = await authenticate(request);

      if (path === "/api/account/me" && method === "GET") {
        return json(await getAccountSnapshot(env, account), 200, account.renewedSession);
      }

      if (path === "/api/account/profile" && method === "GET") {
        return json({ profile: await getProfile(env, account.accountId, account.user) }, 200, account.renewedSession);
      }
      if (path === "/api/account/profile" && method === "PUT") {
        const updated = await saveProfile(env, account, await readBody(request));
        return json({ ok: true, profile: updated }, 200, account.renewedSession);
      }

      if (path === "/api/account/achievement-settings" && method === "GET") {
        return json({ settings: await getAchievementSettings(env, account.accountId) }, 200, account.renewedSession);
      }
      if (path === "/api/account/achievement-settings" && method === "PUT") {
        const profile = await getProfile(env, account.accountId, account.user);
        const settings = await saveAchievementSettings(env, account.accountId, await readBody(request), profile);
        return json({ ok: true, settings }, 200, account.renewedSession);
      }

      if (path === "/api/account/points" && method === "GET") {
        return json({ points: await getPoints(env, account.accountId) }, 200, account.renewedSession);
      }

      if (path === "/api/account/saved-events" && method === "GET") {
        const result = await env.DB.prepare("SELECT event_id,created_at FROM user_saved_events WHERE account_id=? ORDER BY created_at DESC")
          .bind(account.accountId).all();
        return json({ items: result.results || [] }, 200, account.renewedSession);
      }
      const savedMatch = path.match(/^\/api\/account\/saved-events\/([A-Za-z0-9._:-]{2,128})$/);
      if (savedMatch && method === "PUT") {
        const eventId = savedMatch[1];
        const event = await env.DB.prepare("SELECT id FROM events WHERE id=? AND status IN ('published','archived')")
          .bind(eventId).first();
        if (!event) throw new HttpError(404, "This event is unavailable for saving.");
        await env.DB.prepare("INSERT INTO user_saved_events(account_id,event_id,created_at) VALUES(?,?,?) ON CONFLICT(account_id,event_id) DO NOTHING")
          .bind(account.accountId,eventId,now()).run();
        return json({ ok: true, saved: true, eventId }, 200, account.renewedSession);
      }
      if (savedMatch && method === "DELETE") {
        await env.DB.prepare("DELETE FROM user_saved_events WHERE account_id=? AND event_id=?")
          .bind(account.accountId,savedMatch[1]).run();
        return json({ ok: true, saved: false, eventId: savedMatch[1] }, 200, account.renewedSession);
      }

      if (path === "/api/account/followed-artists" && method === "GET") {
        const result = await env.DB.prepare("SELECT artist_id,created_at FROM user_artist_follows WHERE account_id=? ORDER BY created_at DESC")
          .bind(account.accountId).all();
        return json({ items: result.results || [] }, 200, account.renewedSession);
      }
      const followMatch = path.match(/^\/api\/account\/followed-artists\/([A-Za-z0-9._:-]{2,128})$/);
      if (followMatch && method === "PUT") {
        const artistId = followMatch[1];
        const artist = await env.DB.prepare("SELECT id FROM artists WHERE id=? AND status='published'")
          .bind(artistId).first();
        if (!artist) throw new HttpError(404, "This artist is unavailable to follow.");
        await env.DB.prepare("INSERT INTO user_artist_follows(account_id,artist_id,created_at) VALUES(?,?,?) ON CONFLICT(account_id,artist_id) DO NOTHING")
          .bind(account.accountId,artistId,now()).run();
        return json({ ok: true, followed: true, artistId }, 200, account.renewedSession);
      }
      if (followMatch && method === "DELETE") {
        await env.DB.prepare("DELETE FROM user_artist_follows WHERE account_id=? AND artist_id=?")
          .bind(account.accountId,followMatch[1]).run();
        return json({ ok: true, followed: false, artistId: followMatch[1] }, 200, account.renewedSession);
      }

      return json({ error: "Endpoint not found." }, 404, account.renewedSession);
    } catch (error) {
      if (error instanceof HttpError) return json({ error: error.message }, error.status);
      // Avoid logging request headers, cookies, or account session values.
      console.error("EOT native account API request failed", error?.name || "Error");
      return json({ error: "The EOT account request could not be completed." }, 500);
    }
  },
};
