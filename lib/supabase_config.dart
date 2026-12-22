const supabaseProjectUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://uowhbqhtsuorlxtxynyt.supabase.co',
);

const supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVvd2hicWh0c3Vvcmx4dHh5bnl0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc4NTcxMzEsImV4cCI6MjExMzQzMzEzMX0.nmpRlpF1iayd4L9aP76fgt3V7UdvQb5vkGGqxMo208g',
);

const supabaseMobileRedirectUrl = 'io.supabase.tcord://login-callback/';
