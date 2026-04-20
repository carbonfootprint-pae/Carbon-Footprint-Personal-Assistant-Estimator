import { useState } from 'react';
import { Mail, Lock, Eye, EyeOff, Loader2 } from 'lucide-react';
import { signUpWithEmail, signInWithEmail, signInWithGoogle } from '../utils/supabaseClient';
import { toast } from 'sonner';

interface AuthScreenProps {
  name: string;
  householdSize: number;
  onAuthSuccess: (userId: string, email: string) => void;
}

export function AuthScreen({ name, householdSize, onAuthSuccess }: AuthScreenProps) {
  const [mode, setMode] = useState<'choice' | 'email-signup' | 'email-login'>('choice');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [isLoading, setIsLoading] = useState(false);

  const validateEmail = (email: string) => {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return emailRegex.test(email);
  };

  const validatePassword = (password: string) => {
    return password.length >= 6;
  };

  const handleGoogleSignIn = async () => {
    setIsLoading(true);
    try {
      const { data, error } = await signInWithGoogle();
      
      if (error) {
        toast.error('Sign-in failed', {
          description: error.message,
        });
        setIsLoading(false);
        return;
      }

      // Google OAuth will redirect, so user will come back after authentication
      // The session will be handled in App.tsx via onAuthStateChange
    } catch (err) {
      console.error('Google sign-in error:', err);
      toast.error('Something went wrong', {
        description: 'Please try again',
      });
      setIsLoading(false);
    }
  };

  const handleEmailSignUp = async () => {
    if (!validateEmail(email)) {
      toast.error('Invalid email', {
        description: 'Please enter a valid email address',
      });
      return;
    }

    if (!validatePassword(password)) {
      toast.error('Password too short', {
        description: 'Password must be at least 6 characters',
      });
      return;
    }

    setIsLoading(true);
    try {
      const { data, error } = await signUpWithEmail(email, password, name);

      if (error) {
        toast.error('Sign-up failed', {
          description: error.message,
        });
        setIsLoading(false);
        return;
      }

      if (data.user) {
        toast.success('Account created! 🌱', {
          description: 'Welcome to Carbon Tracker',
        });
        onAuthSuccess(data.user.id, email);
      }
    } catch (err) {
      console.error('Email sign-up error:', err);
      toast.error('Something went wrong', {
        description: 'Please try again',
      });
      setIsLoading(false);
    }
  };

  const handleEmailLogin = async () => {
    if (!validateEmail(email)) {
      toast.error('Invalid email', {
        description: 'Please enter a valid email address',
      });
      return;
    }

    if (!validatePassword(password)) {
      toast.error('Password too short', {
        description: 'Password must be at least 6 characters',
      });
      return;
    }

    setIsLoading(true);
    try {
      const { data, error } = await signInWithEmail(email, password);

      if (error) {
        toast.error('Login failed', {
          description: error.message,
        });
        setIsLoading(false);
        return;
      }

      if (data.user) {
        toast.success('Welcome back! 🌱', {
          description: 'Good to see you again',
        });
        onAuthSuccess(data.user.id, email);
      }
    } catch (err) {
      console.error('Email login error:', err);
      toast.error('Something went wrong', {
        description: 'Please try again',
      });
      setIsLoading(false);
    }
  };

  if (mode === 'choice') {
    return (
      <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9] flex items-center justify-center p-4">
        <div className="max-w-md w-full">
          {/* Hero Section */}
          <div className="text-center mb-8 animate-fade-in">
            <div className="text-7xl mb-4">🌍</div>
            <h1 className="text-[#1B5E20] mb-2">Almost there, {name}!</h1>
            <p className="text-[#424242]">Sign in to save your carbon footprint progress</p>
          </div>

          {/* Auth Options */}
          <div className="bg-white/90 backdrop-blur-sm rounded-3xl p-8 shadow-xl animate-slide-up space-y-4">
            {/* Progress Indicator */}
            <div className="flex items-center justify-center gap-2 mb-6">
              <div className="w-8 h-8 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-full flex items-center justify-center text-sm shadow-md">
                ✓
              </div>
              <div className="w-16 h-1 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] rounded-full"></div>
              <div className="w-8 h-8 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-full flex items-center justify-center text-sm shadow-md">
                2
              </div>
              <div className="w-16 h-1 bg-[#E8F5E9] rounded-full"></div>
              <div className="w-8 h-8 bg-[#E8F5E9] text-[#424242] rounded-full flex items-center justify-center text-sm">
                3
              </div>
            </div>

            <p className="text-center text-sm text-[#424242] mb-6">Step 2 of 3</p>

            {/* Google Sign-In */}
            <button
              onClick={handleGoogleSignIn}
              disabled={isLoading}
              className="w-full bg-white border-2 border-gray-200 text-[#424242] py-4 rounded-2xl shadow-md hover-lift flex items-center justify-center gap-3 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {isLoading ? (
                <Loader2 className="w-5 h-5 animate-spin" />
              ) : (
                <>
                  <svg className="w-5 h-5" viewBox="0 0 24 24">
                    <path
                      fill="#4285F4"
                      d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"
                    />
                    <path
                      fill="#34A853"
                      d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"
                    />
                    <path
                      fill="#FBBC05"
                      d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z"
                    />
                    <path
                      fill="#EA4335"
                      d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"
                    />
                  </svg>
                  <span>Continue with Google</span>
                </>
              )}
            </button>

            {/* Divider */}
            <div className="flex items-center gap-4">
              <div className="flex-1 h-px bg-gray-200"></div>
              <span className="text-sm text-[#424242]">or</span>
              <div className="flex-1 h-px bg-gray-200"></div>
            </div>

            {/* Email Sign-Up */}
            <button
              onClick={() => setMode('email-signup')}
              disabled={isLoading}
              className="w-full bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white py-4 rounded-2xl shadow-lg hover-lift flex items-center justify-center gap-3 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              <Mail className="w-5 h-5" />
              <span>Continue with Email</span>
            </button>

            {/* Login Link */}
            <div className="text-center pt-4">
              <p className="text-sm text-[#424242]">
                Already have an account?{' '}
                <button
                  onClick={() => setMode('email-login')}
                  className="text-[#1B5E20] underline hover:text-[#A8E063]"
                >
                  Log in
                </button>
              </p>
            </div>

            {/* Trust Message */}
            <div className="text-center pt-4 border-t border-gray-200">
              <p className="text-xs text-[#424242] flex items-center justify-center gap-2">
                🔒 <span>Your data stays private and secure</span>
              </p>
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (mode === 'email-signup' || mode === 'email-login') {
    const isSignUp = mode === 'email-signup';

    return (
      <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9] flex items-center justify-center p-4">
        <div className="max-w-md w-full">
          {/* Hero Section */}
          <div className="text-center mb-8 animate-fade-in">
            <div className="text-7xl mb-4">📧</div>
            <h1 className="text-[#1B5E20] mb-2">
              {isSignUp ? 'Create your account' : 'Welcome back!'}
            </h1>
            <p className="text-[#424242]">
              {isSignUp ? 'Sign up to start tracking' : 'Log in to continue tracking'}
            </p>
          </div>

          {/* Email Form */}
          <div className="bg-white/90 backdrop-blur-sm rounded-3xl p-8 shadow-xl animate-slide-up space-y-4">
            {/* Back Button */}
            <button
              onClick={() => setMode('choice')}
              className="text-sm text-[#424242] hover:text-[#1B5E20] mb-4"
            >
              ← Back to options
            </button>

            {/* Email Input */}
            <div>
              <label className="block text-sm text-[#424242] mb-2">Email</label>
              <div className="relative">
                <Mail className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-[#424242]" />
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="your@email.com"
                  className="w-full pl-12 pr-4 py-3 rounded-2xl border-2 border-gray-200 focus:border-[#A8E063] focus:outline-none transition-colors"
                  disabled={isLoading}
                />
              </div>
            </div>

            {/* Password Input */}
            <div>
              <label className="block text-sm text-[#424242] mb-2">Password</label>
              <div className="relative">
                <Lock className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-[#424242]" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="At least 6 characters"
                  className="w-full pl-12 pr-12 py-3 rounded-2xl border-2 border-gray-200 focus:border-[#A8E063] focus:outline-none transition-colors"
                  disabled={isLoading}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-4 top-1/2 -translate-y-1/2 text-[#424242] hover:text-[#1B5E20]"
                >
                  {showPassword ? <EyeOff className="w-5 h-5" /> : <Eye className="w-5 h-5" />}
                </button>
              </div>
              {isSignUp && (
                <p className="text-xs text-[#424242] mt-1">
                  Password must be at least 6 characters
                </p>
              )}
            </div>

            {/* Submit Button */}
            <button
              onClick={isSignUp ? handleEmailSignUp : handleEmailLogin}
              disabled={isLoading}
              className="w-full bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white py-4 rounded-2xl shadow-lg hover-lift flex items-center justify-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {isLoading ? (
                <>
                  <Loader2 className="w-5 h-5 animate-spin" />
                  <span>{isSignUp ? 'Creating account...' : 'Logging in...'}</span>
                </>
              ) : (
                <span>{isSignUp ? 'Create Account' : 'Log In'}</span>
              )}
            </button>

            {/* Switch Mode */}
            <div className="text-center pt-4">
              <p className="text-sm text-[#424242]">
                {isSignUp ? 'Already have an account?' : "Don't have an account?"}{' '}
                <button
                  onClick={() => setMode(isSignUp ? 'email-login' : 'email-signup')}
                  className="text-[#1B5E20] underline hover:text-[#A8E063]"
                  disabled={isLoading}
                >
                  {isSignUp ? 'Log in' : 'Sign up'}
                </button>
              </p>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return null;
}
