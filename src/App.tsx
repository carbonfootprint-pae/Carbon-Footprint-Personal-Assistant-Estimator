import { useState, useEffect } from 'react';
import type { UserProfile, DailyEntry, FlightEntry, Badge } from './types';
import { Setup } from './components/Setup';
import { AuthScreen } from './components/AuthScreen';
import { ComprehensiveDashboard } from './components/ComprehensiveDashboard';
import { DetailedDailyLog } from './components/DetailedDailyLog';
import { ExtraInput } from './components/ExtraInput';
import { Progress } from './components/Progress';
import { 
  saveProfile, 
  getProfile, 
  getDailyEntries,
  getFlightEntries,
  checkAndUpdateBadges,
  getBadges 
} from './utils/storage';
import { 
  getCurrentSession, 
  onAuthStateChange, 
  signOut,
  isSupabaseConfigured 
} from './utils/supabaseClient';
import { LayoutDashboard, PlusCircle, TrendingUp, Settings, Menu, X, LogOut, Loader2 } from 'lucide-react';
import { Toaster, toast } from 'sonner';

type View = 'dashboard' | 'log' | 'extra' | 'progress';
type OnboardingStep = 'setup' | 'auth' | 'complete';

export default function App() {
  const [isCheckingAuth, setIsCheckingAuth] = useState(true);
  const [userId, setUserId] = useState<string | null>(null);
  const [userEmail, setUserEmail] = useState<string | null>(null);
  
  const [onboardingStep, setOnboardingStep] = useState<OnboardingStep>('setup');
  const [tempName, setTempName] = useState('');
  const [tempHouseholdSize, setTempHouseholdSize] = useState(1);
  
  const [profile, setProfile] = useState<UserProfile | null>(null);
  const [currentView, setCurrentView] = useState<View>('dashboard');
  const [dailyEntries, setDailyEntries] = useState<DailyEntry[]>([]);
  const [flights, setFlights] = useState<FlightEntry[]>([]);
  const [badges, setBadges] = useState<Badge[]>([]);
  const [menuOpen, setMenuOpen] = useState(false);

  // Check for existing session on mount
  useEffect(() => {
    // If Supabase is not configured, skip auth and check for existing profile
    if (!isSupabaseConfigured) {
      const existingProfile = getProfile();
      if (existingProfile) {
        setProfile(existingProfile);
        loadData(existingProfile);
        setOnboardingStep('complete');
      } else {
        setOnboardingStep('setup');
      }
      setIsCheckingAuth(false);
      return;
    }

    checkSession();

    // Listen for auth changes (Google OAuth redirect, etc.)
    const { data: authListener } = onAuthStateChange((event, session) => {
      if (event === 'SIGNED_IN' && session?.user) {
        setUserId(session.user.id);
        setUserEmail(session.user.email || null);
        
        // Check if profile exists
        const existingProfile = getProfile();
        if (existingProfile) {
          setProfile(existingProfile);
          loadData(existingProfile);
          setOnboardingStep('complete');
        } else {
          // New user after Google sign-in, need to complete profile
          setOnboardingStep('auth');
        }
      } else if (event === 'SIGNED_OUT') {
        setUserId(null);
        setUserEmail(null);
        setProfile(null);
        setOnboardingStep('setup');
      }
    });

    return () => {
      authListener?.subscription.unsubscribe();
    };
  }, []);

  const checkSession = async () => {
    try {
      const { session } = await getCurrentSession();
      
      if (session?.user) {
        setUserId(session.user.id);
        setUserEmail(session.user.email || null);
        
        // Check if profile exists
        const existingProfile = getProfile();
        if (existingProfile) {
          setProfile(existingProfile);
          loadData(existingProfile);
          setOnboardingStep('complete');
        } else {
          // Has session but no profile - show setup
          setOnboardingStep('setup');
        }
      } else {
        // No session - show setup
        setOnboardingStep('setup');
      }
    } catch (error) {
      console.error('Session check error:', error);
      setOnboardingStep('setup');
    } finally {
      setIsCheckingAuth(false);
    }
  };

  const loadData = (userProfile: UserProfile) => {
    const entries = getDailyEntries(userProfile.id);
    setDailyEntries(entries);
    
    const userFlights = getFlightEntries(userProfile.id);
    setFlights(userFlights);
    
    const userBadges = checkAndUpdateBadges(userProfile, entries);
    setBadges(userBadges);
  };

  const handleSetupComplete = (name: string, householdSize: number) => {
    // If Supabase is not configured, create profile directly without authentication
    if (!isSupabaseConfigured) {
      const newProfile: UserProfile = {
        id: crypto.randomUUID(), // Generate a local ID
        name,
        householdSize,
        createdAt: new Date().toISOString(),
      };
      
      saveProfile(newProfile);
      setProfile(newProfile);
      loadData(newProfile);
      setOnboardingStep('complete');
      setCurrentView('log');
      
      toast.success('Profile created! 🌱', {
        description: 'Start logging your daily activities',
      });
      return;
    }
    
    // Otherwise, proceed with authentication
    setTempName(name);
    setTempHouseholdSize(householdSize);
    setOnboardingStep('auth');
  };

  const handleAuthSuccess = (authUserId: string, email: string) => {
    setUserId(authUserId);
    setUserEmail(email);

    // Create profile
    const newProfile: UserProfile = {
      id: authUserId, // Use Supabase user ID
      name: tempName,
      householdSize: tempHouseholdSize,
      createdAt: new Date().toISOString(),
    };

    saveProfile(newProfile);
    setProfile(newProfile);
    loadData(newProfile);
    setOnboardingStep('complete');
    setCurrentView('log'); // Start with daily log
    
    toast.success('Account created! 🌱', {
      description: 'Start logging your daily activities',
    });
  };

  const handleLogSaved = () => {
    if (profile) {
      loadData(profile);
      setCurrentView('dashboard');
    }
  };

  const handleExtraUpdate = () => {
    if (profile) {
      const updatedProfile = getProfile();
      if (updatedProfile) {
        setProfile(updatedProfile);
        loadData(updatedProfile);
      }
    }
  };

  const handleSignOut = async () => {
    const { error } = await signOut();
    if (error) {
      toast.error('Sign out failed', {
        description: error.message,
      });
      return;
    }

    // Clear local state
    setUserId(null);
    setUserEmail(null);
    setProfile(null);
    setDailyEntries([]);
    setFlights([]);
    setBadges([]);
    setOnboardingStep('setup');
    
    toast.success('Signed out', {
      description: 'See you next time! 🌍',
    });
  };

  // Loading state while checking auth
  if (isCheckingAuth) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9] flex items-center justify-center">
        <div className="text-center">
          <Loader2 className="w-12 h-12 text-[#A8E063] animate-spin mx-auto mb-4" />
          <p className="text-[#424242]">Loading...</p>
        </div>
      </div>
    );
  }

  // Show setup if not authenticated or no profile
  if (onboardingStep === 'setup') {
    return <Setup onComplete={handleSetupComplete} />;
  }

  // Show auth screen after setup
  if (onboardingStep === 'auth') {
    return (
      <AuthScreen
        name={tempName}
        householdSize={tempHouseholdSize}
        onAuthSuccess={handleAuthSuccess}
      />
    );
  }

  // Main app (authenticated with profile)
  if (!profile) {
    return null; // Shouldn't happen, but TypeScript safety
  }

  const navItems = [
    { id: 'dashboard' as View, label: 'Dashboard', icon: LayoutDashboard },
    { id: 'log' as View, label: 'Daily Log', icon: PlusCircle },
    { id: 'extra' as View, label: 'Extra Input', icon: Settings },
    { id: 'progress' as View, label: 'Progress', icon: TrendingUp },
  ];

  return (
    <>
      <Toaster position="top-center" richColors />
      <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9]">
        {/* Mobile Header */}
        <div className="lg:hidden bg-white/90 backdrop-blur-sm border-b border-green-100 px-4 py-4 flex items-center justify-between sticky top-0 z-20 shadow-sm">
          <div className="flex items-center gap-2">
            <span className="text-2xl">🌍</span>
            <div>
              <h1 className="text-lg text-[#1B5E20]">Carbon Tracker</h1>
              <p className="text-xs text-[#424242]">Hi, {profile.name}</p>
            </div>
          </div>
          <button
            onClick={() => setMenuOpen(!menuOpen)}
            className="p-2 hover:bg-green-50 rounded-xl transition-colors"
          >
            {menuOpen ? <X className="w-6 h-6 text-[#1B5E20]" /> : <Menu className="w-6 h-6 text-[#1B5E20]" />}
          </button>
        </div>

        {/* Mobile Navigation */}
        {menuOpen && (
          <div className="lg:hidden fixed inset-0 top-[73px] bg-white/95 backdrop-blur-sm z-10 p-4 animate-fade-in">
            <nav className="space-y-2">
              {navItems.map(item => (
                <button
                  key={item.id}
                  onClick={() => {
                    setCurrentView(item.id);
                    setMenuOpen(false);
                  }}
                  className={`w-full flex items-center gap-3 px-4 py-3 rounded-2xl transition-all ${
                    currentView === item.id
                      ? 'bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white shadow-md'
                      : 'hover:bg-[#E8F5E9] text-[#424242]'
                  }`}
                >
                  <item.icon className="w-5 h-5" />
                  <span>{item.label}</span>
                </button>
              ))}
              
              {/* Sign Out (Mobile) */}
              <button
                onClick={handleSignOut}
                className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl hover:bg-red-50 text-red-600 transition-all"
              >
                <LogOut className="w-5 h-5" />
                <span>Sign Out</span>
              </button>
            </nav>
          </div>
        )}

        <div className="flex">
          {/* Desktop Sidebar */}
          <aside className="hidden lg:block w-64 bg-white/80 backdrop-blur-sm border-r border-green-100 min-h-screen sticky top-0">
            <div className="p-6">
              <div className="flex items-center gap-2 mb-2">
                <span className="text-3xl">🌍</span>
                <h1 className="text-2xl text-[#1B5E20]">Carbon Tracker</h1>
              </div>
              <p className="text-sm text-[#424242]">Hi, {profile.name} 👋</p>
              <div className="mt-2 text-xs text-[#424242]">
                <div className="flex items-center gap-2">
                  <span>📧</span>
                  <span className="truncate">{userEmail}</span>
                </div>
                <div className="flex items-center gap-2 mt-1">
                  <span>👨‍👩‍👧</span>
                  <span>Household: {profile.householdSize}</span>
                </div>
                {profile.monthlyEnergy && (
                  <div className="flex items-center gap-2 mt-1">
                    <span>⚡</span>
                    <span>Energy: {profile.monthlyEnergy.electricityKwh} kWh/mo</span>
                  </div>
                )}
              </div>
            </div>
            
            <nav className="px-4 space-y-2">
              {navItems.map(item => (
                <button
                  key={item.id}
                  onClick={() => setCurrentView(item.id)}
                  className={`w-full flex items-center gap-3 px-4 py-3 rounded-2xl transition-all hover-lift ${
                    currentView === item.id
                      ? 'bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white shadow-md'
                      : 'hover:bg-[#E8F5E9] text-[#424242]'
                  }`}
                >
                  <item.icon className="w-5 h-5" />
                  <span>{item.label}</span>
                </button>
              ))}
            </nav>

            <div className="p-6 mt-8">
              <div className="bg-gradient-to-br from-[#E8F5E9] to-[#F1F8E9] rounded-2xl p-4 border border-green-200 shadow-sm">
                <p className="text-sm text-[#424242]">
                  💡 <span className="text-[#1B5E20]">Tip:</span> Log daily for AI-powered insights!
                </p>
              </div>
            </div>

            {/* Quick Stats in Sidebar */}
            {dailyEntries.length > 0 && (
              <div className="px-6 space-y-3">
                <div className="bg-white rounded-2xl p-4 shadow-sm border border-green-100">
                  <p className="text-xs text-[#424242] mb-2">Your Progress</p>
                  <div className="flex items-center gap-2">
                    <div className="w-12 h-12 bg-gradient-to-br from-[#A8E063] to-[#56AB2F] rounded-full flex items-center justify-center text-white text-xl">
                      {dailyEntries.length}
                    </div>
                    <div className="flex-1">
                      <p className="text-sm text-[#1B5E20]">Days Logged</p>
                      <p className="text-xs text-[#424242]">Keep it up!</p>
                    </div>
                  </div>
                </div>

                {flights.length > 0 && (
                  <div className="bg-[#E3F2FD] rounded-2xl p-4 shadow-sm border border-blue-200">
                    <p className="text-xs text-[#424242] mb-1">Flights Logged</p>
                    <p className="text-2xl text-[#1B5E20]">✈️ {flights.length}</p>
                  </div>
                )}
              </div>
            )}

            {/* Sign Out Button */}
            <div className="px-6 mt-6">
              <button
                onClick={handleSignOut}
                className="w-full flex items-center justify-center gap-2 px-4 py-3 rounded-2xl bg-red-50 text-red-600 hover:bg-red-100 transition-colors"
              >
                <LogOut className="w-4 h-4" />
                <span className="text-sm">Sign Out</span>
              </button>
            </div>
          </aside>

          {/* Main Content */}
          <main className="flex-1 p-4 lg:p-8 max-w-7xl mx-auto w-full">
            <div className="animate-slide-up">
              {currentView === 'dashboard' && (
                <ComprehensiveDashboard 
                  profile={profile} 
                  dailyEntries={dailyEntries}
                  flights={flights}
                />
              )}
              
              {currentView === 'log' && (
                <DetailedDailyLog 
                  profile={profile} 
                  onLogSaved={handleLogSaved}
                />
              )}

              {currentView === 'extra' && (
                <ExtraInput
                  profile={profile}
                  onUpdate={handleExtraUpdate}
                />
              )}
              
              {currentView === 'progress' && (
                <Progress 
                  dailyEntries={dailyEntries}
                  badges={badges} 
                />
              )}
            </div>
          </main>
        </div>
      </div>
    </>
  );
}