import { useState } from 'react';
import { Users, Minus, Plus } from 'lucide-react';

interface SetupProps {
  onComplete: (name: string, householdSize: number) => void;
}

export function Setup({ onComplete }: SetupProps) {
  const [name, setName] = useState('');
  const [householdSize, setHouseholdSize] = useState(1);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;

    onComplete(name.trim(), householdSize);
  };

  const incrementHousehold = () => {
    if (householdSize < 17) {
      setHouseholdSize(householdSize + 1);
    }
  };

  const decrementHousehold = () => {
    if (householdSize > 1) {
      setHouseholdSize(householdSize - 1);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9] flex flex-col items-center justify-center p-4">
      <div className="w-full max-w-sm md:max-w-md">
        {/* Hero Section */}
        <div className="text-center mb-6 animate-fade-in">
          <div className="text-6xl md:text-7xl mb-4">🌍</div>
          <h1 className="text-2xl md:text-4xl font-bold text-[#1B5E20] leading-snug mb-3">
            Carbon Footprint Personal Assistant Estimator
          </h1>
          <p className="text-sm md:text-base text-[#424242]">
            Track your environmental impact and get personalized recommendations
          </p>
        </div>

        {/* Setup Form */}
        <form onSubmit={handleSubmit} className="bg-white/90 backdrop-blur-sm rounded-2xl p-6 md:p-8 shadow-lg animate-slide-up space-y-4 md:space-y-6">
          {/* Progress Indicator */}
          <div className="flex items-center justify-center gap-1 md:gap-2 mb-4 md:mb-6">
            <div className="w-6 h-6 md:w-8 md:h-8 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-full flex items-center justify-center text-xs md:text-sm shadow-md">
              1
            </div>
            <div className="w-12 h-1 md:w-16 bg-[#E8F5E9] rounded-full"></div>
            <div className="w-6 h-6 md:w-8 md:h-8 bg-[#E8F5E9] text-[#424242] rounded-full flex items-center justify-center text-xs md:text-sm">
              2
            </div>
            <div className="w-12 h-1 md:w-16 bg-[#E8F5E9] rounded-full"></div>
            <div className="w-6 h-6 md:w-8 md:h-8 bg-[#E8F5E9] text-[#424242] rounded-full flex items-center justify-center text-xs md:text-sm">
              3
            </div>
          </div>

          <p className="text-center text-xs md:text-sm text-[#424242]">Step 1 of 3</p>

          {/* Name Input */}
          <div>
            <label className="block text-xs md:text-sm text-[#424242] mb-1 md:mb-2">
              What's your name?
            </label>
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Enter your name"
              className="w-full px-3 py-2 md:px-4 md:py-3 rounded-xl md:rounded-2xl border border-gray-200 focus:border-[#A8E063] focus:outline-none transition-colors"
              required
            />
          </div>

          {/* Household Size Stepper */}
          <div>
            <label className="block text-xs md:text-sm text-[#424242] mb-1 md:mb-2 flex items-center gap-2">
              <Users className="w-4 h-4" />
              <span>Household Members</span>
            </label>
            <p className="text-xs text-[#424242] mb-2 md:mb-3 opacity-75">
              Include everyone living in your home
            </p>

            <div className="flex items-center justify-center gap-3 md:gap-4 bg-[#E8F5E9] rounded-xl md:rounded-2xl p-4 md:p-6 border border-[#A8E063]">
              <button
                type="button"
                onClick={decrementHousehold}
                disabled={householdSize <= 1}
                className={`w-10 h-10 md:w-12 md:h-12 rounded-lg md:rounded-xl flex items-center justify-center transition-all shadow-md ${
                  householdSize <= 1
                    ? 'bg-gray-200 text-gray-400 cursor-not-allowed'
                    : 'bg-white text-[#1B5E20] hover:bg-[#A8E063] hover:text-white hover-lift'
                }`}
              >
                <Minus className="w-4 h-4 md:w-5 md:h-5" />
              </button>

              <div className="flex-1 max-w-[80px] md:max-w-[120px] text-center animate-scale-in">
                <div className="text-4xl md:text-5xl text-[#1B5E20] mb-1 transition-all duration-300">
                  {householdSize}
                </div>
                <p className="text-xs md:text-sm text-[#424242]">
                  {householdSize === 1 ? 'person' : 'people'}
                </p>
              </div>

              <button
                type="button"
                onClick={incrementHousehold}
                disabled={householdSize >= 17}
                className={`w-10 h-10 md:w-12 md:h-12 rounded-lg md:rounded-xl flex items-center justify-center transition-all shadow-md ${
                  householdSize >= 17
                    ? 'bg-gray-200 text-gray-400 cursor-not-allowed'
                    : 'bg-white text-[#1B5E20] hover:bg-[#A8E063] hover:text-white hover-lift'
                }`}
              >
                <Plus className="w-4 h-4 md:w-5 md:h-5" />
              </button>
            </div>

            <div className="mt-1 md:mt-2 text-center">
              <p className="text-xs md:text-sm text-[#424242]">
                Select between 1 and 17 members
              </p>
            </div>
          </div>

          {/* Submit Button */}
          <button
            type="submit"
            disabled={!name.trim()}
            className="w-full bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white py-3 md:py-4 rounded-xl md:rounded-2xl shadow-md md:shadow-lg hover-lift flex items-center justify-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed disabled:hover:scale-100"
          >
            <span className="text-sm md:text-base">Continue</span>
            <span className="text-sm md:text-base">→</span>
          </button>

          {/* Trust Message */}
          <div className="text-center pt-3 md:pt-4 border-t border-gray-200">
            <p className="text-xs md:text-sm text-[#424242] flex items-center justify-center gap-2">
              🔒 <span>Your data stays private and secure</span>
            </p>
          </div>
        </form>
      </div>
    </div>
  );
}