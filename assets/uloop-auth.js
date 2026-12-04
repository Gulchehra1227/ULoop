// ULoop shared auth — connects every page to the same Supabase project.
// Usage:  const sb = await ULoop.init();   // null if Supabase is not set up yet
(function () {
  let readyPromise = null;
  let client = null;

  function loadScript(src) {
    return new Promise((resolve, reject) => {
      const s = document.createElement("script");
      s.src = src;
      s.onload = resolve;
      s.onerror = () => reject(new Error("Could not load " + src));
      document.head.appendChild(s);
    });
  }

  async function init() {
    if (readyPromise) return readyPromise;
    readyPromise = (async () => {
      try {
        const r = await fetch("/api/config", { cache: "no-store" });
        if (!r.ok) return null;
        const cfg = await r.json();
        if (!cfg.supabaseUrl || !cfg.supabaseAnonKey) return null;
        if (!window.supabase) {
          await loadScript("https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2");
        }
        client = window.supabase.createClient(cfg.supabaseUrl, cfg.supabaseAnonKey);
        return client;
      } catch (e) {
        console.warn("[ULoop] Supabase not available:", e.message);
        return null;
      }
    })();
    return readyPromise;
  }

  async function getUser() {
    const sb = await init();
    if (!sb) return null;
    const { data } = await sb.auth.getSession();
    return data.session ? data.session.user : null;
  }

  async function getProfile() {
    const sb = await init();
    const user = await getUser();
    if (!sb || !user) return null;
    const { data, error } = await sb.from("profiles").select("*").eq("id", user.id).maybeSingle();
    if (error) throw error;
    return data;
  }

  async function signUp({ email, password, fullName, role, year }) {
    const sb = await init();
    const { data, error } = await sb.auth.signUp({
      email,
      password,
      options: {
        data: { full_name: fullName, role: role || "student", year: year || "" },
        emailRedirectTo: window.location.origin + "/index.html",
      },
    });
    if (error) throw error;
    // session is null when "Confirm email" is turned on in Supabase
    return { needsConfirmation: !data.session, user: data.user };
  }

  async function signIn(email, password) {
    const sb = await init();
    const { data, error } = await sb.auth.signInWithPassword({ email, password });
    if (error) throw error;
    return data.user;
  }

  async function signOut() {
    const sb = await init();
    if (sb) await sb.auth.signOut();
  }

  function friendlyError(err) {
    const m = (err && (err.message || err.error_description)) || String(err);
    if (/Invalid login credentials/i.test(m)) return "Wrong email or password. Please try again.";
    if (/Email not confirmed/i.test(m)) return "Please confirm your email first — check your inbox.";
    if (/already registered/i.test(m)) return "This email already has an account. Try logging in.";
    if (/RATE_LIMIT/.test(m)) return m.replace(/^.*RATE_LIMIT:\s*/, "") + ".";
    if (/duplicate key|unique/i.test(m)) return "You've already done that.";
    if (/row-level security/i.test(m)) return "You don't have permission to do that.";
    if (/linkedin_url_check/i.test(m)) return "LinkedIn URL must start with https://www.linkedin.com/";
    if (/check constraint/i.test(m)) return "Some fields have an invalid value. Please check links start with https://";
    if (/Failed to fetch|NetworkError/i.test(m)) return "Network error — check your connection.";
    return m;
  }
    window.ULoop = { init, getUser, getProfile, signUp, signIn, signOut, friendlyError };
})();
