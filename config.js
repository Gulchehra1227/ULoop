// Vercel serverless function: gives the website its PUBLIC Supabase settings.
// Set SUPABASE_URL and SUPABASE_ANON_KEY in Vercel → Project → Settings → Environment Variables.
// The anon key is designed to be public; Row Level Security in supabase/schema.sql protects the data.
// Never put the service_role key here.

module.exports = (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  res.status(200).json({
    supabaseUrl: process.env.SUPABASE_URL || "",
    supabaseAnonKey: process.env.SUPABASE_ANON_KEY || "",
  });
};
