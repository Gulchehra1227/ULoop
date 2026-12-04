// Vercel serverless function: gives the website its PUBLIC Supabase settings.
// Works with the Vercel ↔ Supabase integration (it adds these variables automatically)
// and with variables you add by hand. Only public keys are used — never the secret/service_role key.

module.exports = (req, res) => {
  const env = process.env;
  res.setHeader("Cache-Control", "no-store");
  res.status(200).json({
    supabaseUrl: env.SUPABASE_URL || env.NEXT_PUBLIC_SUPABASE_URL || "",
    supabaseAnonKey:
      env.SUPABASE_PUBLISHABLE_KEY ||
      env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY ||
      env.SUPABASE_ANON_KEY ||
      env.NEXT_PUBLIC_SUPABASE_ANON_KEY ||
      "",
  });
};
