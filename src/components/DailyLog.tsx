import { useState, useEffect } from 'react';
import type { DailyEntry, UserProfile } from '../types';
import { calculateDailyCO2 } from '../utils/dailyCalculator';
import { saveDailyEntry, getDailyEntry } from '../utils/storage';
import { Car, Home, Utensils, CheckCircle2, Calendar } from 'lucide-react';
import { toast } from 'sonner';

interface DailyLogProps {
  profile: UserProfile;
  onLogSaved: () => void;
}

export function DailyLog({ profile, onLogSaved }: DailyLogProps) {
  const today = new Date().toISOString().split('T')[0];
  const [selectedDate, setSelectedDate] = useState(today);
  
  const [transportation, setTransportation] = useState<'none' | 'low' | 'high'>('low');
  const [energy, setEnergy] = useState<'low' | 'normal' | 'high'>('normal');
  const [diet, setDiet] = useState<'veg' | 'mixed' | 'meat-heavy'>('mixed');
  const [isLoading, setIsLoading] = useState(false);

  // Load existing entry for selected date
  useEffect(() => {
    const existingEntry = getDailyEntry(profile.id, selectedDate);
    if (existingEntry) {
      setTransportation(existingEntry.transportation);
      setEnergy(existingEntry.energy);
      setDiet(existingEntry.diet);
    } else {
      // Reset to defaults if no entry exists
      setTransportation('low');
      setEnergy('normal');
      setDiet('mixed');
    }
  }, [selectedDate, profile.id]);

  const handleSave = () => {
    setIsLoading(true);
    
    // Calculate CO2
    const calculatedCO2 = calculateDailyCO2(
      transportation,
      energy,
      diet,
      profile.householdSize
    );

    // Create daily entry
    const entry: DailyEntry = {
      id: crypto.randomUUID(),
      userId: profile.id,
      date: selectedDate,
      transportation,
      energy,
      diet,
      calculatedCO2,
      createdAt: new Date().toISOString(),
    };

    // Save to storage
    saveDailyEntry(entry);
    
    setTimeout(() => {
      setIsLoading(false);
      toast.success('Daily log saved!', {
        description: `Total: ${calculatedCO2.total} kg CO₂`,
      });
      onLogSaved();
    }, 300);
  };

  const isToday = selectedDate === today;
  const existingEntry = getDailyEntry(profile.id, selectedDate);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-[#1B5E20]">Daily Log</h2>
          <p className="text-[#424242]">Quick inputs for today's activities</p>
        </div>
        <div className="flex items-center gap-2 bg-white/80 backdrop-blur-sm px-4 py-2 rounded-2xl shadow-md">
          <Calendar className="w-4 h-4 text-[#1B5E20]" />
          <input
            type="date"
            value={selectedDate}
            max={today}
            onChange={(e) => setSelectedDate(e.target.value)}
            className="bg-transparent text-[#1B5E20] outline-none"
          />
        </div>
      </div>

      {/* Transportation */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#4FC3F7] rounded-2xl flex items-center justify-center shadow-md">
            <Car className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">🚗 Transportation</h3>
            <p className="text-sm text-[#424242]">How much did you travel?</p>
          </div>
        </div>

        <div className="grid grid-cols-3 gap-3">
          <button
            onClick={() => setTransportation('none')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              transportation === 'none'
                ? 'bg-[#E1F5FE] border-[#4FC3F7] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#4FC3F7]'
            }`}
          >
            <div className="text-2xl mb-2">🚶</div>
            <p className="text-sm text-[#1B5E20]">None</p>
            <p className="text-xs text-[#424242] mt-1">Walking/Biking</p>
          </button>

          <button
            onClick={() => setTransportation('low')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              transportation === 'low'
                ? 'bg-[#E1F5FE] border-[#4FC3F7] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#4FC3F7]'
            }`}
          >
            <div className="text-2xl mb-2">🚌</div>
            <p className="text-sm text-[#1B5E20]">Low</p>
            <p className="text-xs text-[#424242] mt-1">Public transit</p>
          </button>

          <button
            onClick={() => setTransportation('high')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              transportation === 'high'
                ? 'bg-[#E1F5FE] border-[#4FC3F7] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#4FC3F7]'
            }`}
          >
            <div className="text-2xl mb-2">🚗</div>
            <p className="text-sm text-[#1B5E20]">High</p>
            <p className="text-xs text-[#424242] mt-1">Driving/Long</p>
          </button>
        </div>
      </div>

      {/* Energy */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#FFB74D] rounded-2xl flex items-center justify-center shadow-md">
            <Home className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">⚡ Home Energy</h3>
            <p className="text-sm text-[#424242]">Energy usage today?</p>
          </div>
        </div>

        <div className="grid grid-cols-3 gap-3">
          <button
            onClick={() => setEnergy('low')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              energy === 'low'
                ? 'bg-[#FFF3E0] border-[#FFB74D] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#FFB74D]'
            }`}
          >
            <div className="text-2xl mb-2">🌙</div>
            <p className="text-sm text-[#1B5E20]">Low</p>
            <p className="text-xs text-[#424242] mt-1">Minimal use</p>
          </button>

          <button
            onClick={() => setEnergy('normal')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              energy === 'normal'
                ? 'bg-[#FFF3E0] border-[#FFB74D] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#FFB74D]'
            }`}
          >
            <div className="text-2xl mb-2">💡</div>
            <p className="text-sm text-[#1B5E20]">Normal</p>
            <p className="text-xs text-[#424242] mt-1">Average use</p>
          </button>

          <button
            onClick={() => setEnergy('high')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              energy === 'high'
                ? 'bg-[#FFF3E0] border-[#FFB74D] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#FFB74D]'
            }`}
          >
            <div className="text-2xl mb-2">🔥</div>
            <p className="text-sm text-[#1B5E20]">High</p>
            <p className="text-xs text-[#424242] mt-1">Heavy use</p>
          </button>
        </div>
      </div>

      {/* Diet */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#A8E063] rounded-2xl flex items-center justify-center shadow-md">
            <Utensils className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">🍽 Diet</h3>
            <p className="text-sm text-[#424242]">What did you eat today?</p>
          </div>
        </div>

        <div className="grid grid-cols-3 gap-3">
          <button
            onClick={() => setDiet('veg')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              diet === 'veg'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🥗</div>
            <p className="text-sm text-[#1B5E20]">Veg</p>
            <p className="text-xs text-[#424242] mt-1">Plant-based</p>
          </button>

          <button
            onClick={() => setDiet('mixed')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              diet === 'mixed'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🍱</div>
            <p className="text-sm text-[#1B5E20]">Mixed</p>
            <p className="text-xs text-[#424242] mt-1">Balanced diet</p>
          </button>

          <button
            onClick={() => setDiet('meat-heavy')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              diet === 'meat-heavy'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🥩</div>
            <p className="text-sm text-[#1B5E20]">Meat-heavy</p>
            <p className="text-xs text-[#424242] mt-1">Lots of meat</p>
          </button>
        </div>
      </div>

      {/* Save Button */}
      <button
        onClick={handleSave}
        disabled={isLoading}
        className="w-full bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white py-4 rounded-2xl shadow-lg hover-lift flex items-center justify-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed"
      >
        {isLoading ? (
          <span>Saving...</span>
        ) : (
          <>
            <CheckCircle2 className="w-5 h-5" />
            <span>{existingEntry ? 'Update' : 'Save'} Daily Log</span>
          </>
        )}
      </button>

      {!isToday && (
        <div className="bg-[#FFF9C4] rounded-2xl p-4 text-center border-2 border-[#F57C00]">
          <p className="text-sm text-[#1B5E20]">
            📅 You're logging for {new Date(selectedDate).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })}
          </p>
        </div>
      )}
    </div>
  );
}
