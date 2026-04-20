import { useState, useEffect } from 'react';
import type { DailyEntry, UserProfile } from '../types';
import { calculateDetailedDailyCO2, calculatePlastic } from '../utils/detailedCalculator';
import { saveDailyEntry, getDailyEntry } from '../utils/storage';
import { Car, Home, Utensils, CheckCircle2, Calendar, Droplet, Leaf, ShoppingBag, Coffee } from 'lucide-react';
import { toast } from 'sonner';

interface DetailedDailyLogProps {
  profile: UserProfile;
  onLogSaved: () => void;
}

export function DetailedDailyLog({ profile, onLogSaved }: DetailedDailyLogProps) {
  const today = new Date().toISOString().split('T')[0];
  const [selectedDate, setSelectedDate] = useState(today);
  
  // Transport
  const [transportMode, setTransportMode] = useState<'car' | 'bus' | 'train' | 'bike' | 'walk' | 'none'>('car');
  const [transportDistance, setTransportDistance] = useState(10);
  
  // Diet
  const [dietImpact, setDietImpact] = useState<'low' | 'medium' | 'high'>('medium');
  const [dietServings, setDietServings] = useState(3);
  
  // Habits
  const [turnedOffLights, setTurnedOffLights] = useState(false);
  const [usedReusableItems, setUsedReusableItems] = useState(false);
  const [shorterShower, setShorterShower] = useState(false);
  const [airDriedClothes, setAirDriedClothes] = useState(false);
  
  // Plastic
  const [plasticBottles, setPlasticBottles] = useState(0);
  const [plasticPackaging, setPlasticPackaging] = useState(0);
  const [plasticBags, setPlasticBags] = useState(0);
  
  // Plastic-free goals
  const [refusedStraw, setRefusedStraw] = useState(false);
  const [usedOwnBag, setUsedOwnBag] = useState(false);
  const [choseNonPlastic, setChoseNonPlastic] = useState(false);
  
  const [isLoading, setIsLoading] = useState(false);

  // Load existing entry for selected date
  useEffect(() => {
    const existingEntry = getDailyEntry(profile.id, selectedDate);
    if (existingEntry) {
      setTransportMode(existingEntry.transportation.mode);
      setTransportDistance(existingEntry.transportation.distanceKm);
      setDietImpact(existingEntry.diet.impact);
      setDietServings(existingEntry.diet.servings || 3);
      setTurnedOffLights(existingEntry.habits.turnedOffLights);
      setUsedReusableItems(existingEntry.habits.usedReusableItems);
      setShorterShower(existingEntry.habits.shorterShower);
      setAirDriedClothes(existingEntry.habits.airDriedClothes);
      setPlasticBottles(existingEntry.plastic.bottles);
      setPlasticPackaging(existingEntry.plastic.packaging);
      setPlasticBags(existingEntry.plastic.bags);
      setRefusedStraw(existingEntry.plasticFreeGoals.refusedStraw);
      setUsedOwnBag(existingEntry.plasticFreeGoals.usedOwnBag);
      setChoseNonPlastic(existingEntry.plasticFreeGoals.choseNonPlastic);
    } else {
      // Reset to defaults
      setTransportMode('car');
      setTransportDistance(10);
      setDietImpact('medium');
      setDietServings(3);
      setTurnedOffLights(false);
      setUsedReusableItems(false);
      setShorterShower(false);
      setAirDriedClothes(false);
      setPlasticBottles(0);
      setPlasticPackaging(0);
      setPlasticBags(0);
      setRefusedStraw(false);
      setUsedOwnBag(false);
      setChoseNonPlastic(false);
    }
  }, [selectedDate, profile.id]);

  const handleSave = () => {
    setIsLoading(true);
    
    // Calculate CO2
    const monthlyEnergy = profile.monthlyEnergy?.electricityKwh || 0;
    const calculatedCO2 = calculateDetailedDailyCO2(
      { mode: transportMode, distanceKm: transportDistance },
      { impact: dietImpact, servings: dietServings },
      { turnedOffLights, usedReusableItems, shorterShower, airDriedClothes },
      monthlyEnergy,
      profile.householdSize
    );

    // Calculate plastic
    const calculatedPlastic = calculatePlastic(
      { bottles: plasticBottles, packaging: plasticPackaging, bags: plasticBags },
      { refusedStraw, usedOwnBag, choseNonPlastic }
    );

    // Create daily entry
    const entry: DailyEntry = {
      id: crypto.randomUUID(),
      userId: profile.id,
      date: selectedDate,
      transportation: { mode: transportMode, distanceKm: transportDistance },
      diet: { impact: dietImpact, servings: dietServings },
      habits: { turnedOffLights, usedReusableItems, shorterShower, airDriedClothes },
      plastic: { bottles: plasticBottles, packaging: plasticPackaging, bags: plasticBags },
      plasticFreeGoals: { refusedStraw, usedOwnBag, choseNonPlastic },
      calculatedCO2,
      calculatedPlastic,
      createdAt: new Date().toISOString(),
    };

    // Save to storage
    saveDailyEntry(entry);
    
    setTimeout(() => {
      setIsLoading(false);
      toast.success('Daily log saved!', {
        description: `${calculatedCO2.total} kg CO₂ | ${calculatedPlastic.total}g plastic`,
      });
      onLogSaved();
    }, 300);
  };

  const isToday = selectedDate === today;
  const existingEntry = getDailyEntry(profile.id, selectedDate);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-4">
        <div>
          <h2 className="text-[#1B5E20]">Daily Log</h2>
          <p className="text-[#424242]">Track your daily activities</p>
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
            <p className="text-sm text-[#424242]">Mode and distance traveled</p>
          </div>
        </div>

        {/* Transport Mode */}
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-2 mb-4">
          {[
            { mode: 'car' as const, emoji: '🚗', label: 'Car' },
            { mode: 'bus' as const, emoji: '🚌', label: 'Bus' },
            { mode: 'train' as const, emoji: '🚆', label: 'Train' },
            { mode: 'bike' as const, emoji: '🚴', label: 'Bike' },
            { mode: 'walk' as const, emoji: '🚶', label: 'Walk' },
            { mode: 'none' as const, emoji: '🏠', label: 'None' },
          ].map(({ mode, emoji, label }) => (
            <button
              key={mode}
              onClick={() => setTransportMode(mode)}
              className={`p-3 rounded-2xl border-2 transition-all ${
                transportMode === mode
                  ? 'bg-[#E1F5FE] border-[#4FC3F7] shadow-md'
                  : 'bg-white border-gray-200 hover:border-[#4FC3F7]'
              }`}
            >
              <div className="text-2xl mb-1">{emoji}</div>
              <p className="text-xs text-[#1B5E20]">{label}</p>
            </button>
          ))}
        </div>

        {/* Distance */}
        <div>
          <label className="text-sm text-[#424242] mb-2 block flex items-center justify-between">
            <span>Distance (km)</span>
            <span className="text-[#1B5E20]">{transportDistance} km</span>
          </label>
          <input
            type="range"
            min="0"
            max="100"
            value={transportDistance}
            onChange={(e) => setTransportDistance(parseInt(e.target.value))}
            className="w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer accent-[#4FC3F7]"
          />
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
            <p className="text-sm text-[#424242]">What you ate today</p>
          </div>
        </div>

        <div className="grid grid-cols-3 gap-3 mb-4">
          <button
            onClick={() => setDietImpact('low')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              dietImpact === 'low'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🥗</div>
            <p className="text-sm text-[#1B5E20]">Low</p>
            <p className="text-xs text-[#424242] mt-1">Plant-based</p>
          </button>

          <button
            onClick={() => setDietImpact('medium')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              dietImpact === 'medium'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🍱</div>
            <p className="text-sm text-[#1B5E20]">Medium</p>
            <p className="text-xs text-[#424242] mt-1">Veg/Poultry</p>
          </button>

          <button
            onClick={() => setDietImpact('high')}
            className={`p-4 rounded-2xl border-2 transition-all ${
              dietImpact === 'high'
                ? 'bg-[#E8F5E9] border-[#A8E063] shadow-md'
                : 'bg-white border-gray-200 hover:border-[#A8E063]'
            }`}
          >
            <div className="text-2xl mb-2">🥩</div>
            <p className="text-sm text-[#1B5E20]">High</p>
            <p className="text-xs text-[#424242] mt-1">Meat-heavy</p>
          </button>
        </div>

        {/* Servings */}
        <div>
          <label className="text-sm text-[#424242] mb-2 block flex items-center justify-between">
            <span>Number of meals</span>
            <span className="text-[#1B5E20]">{dietServings}</span>
          </label>
          <input
            type="range"
            min="1"
            max="5"
            value={dietServings}
            onChange={(e) => setDietServings(parseInt(e.target.value))}
            className="w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer accent-[#A8E063]"
          />
        </div>
      </div>

      {/* Daily Habits */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#66BB6A] rounded-2xl flex items-center justify-center shadow-md">
            <CheckCircle2 className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">✅ Daily Habits</h3>
            <p className="text-sm text-[#424242]">Small actions that make a difference</p>
          </div>
        </div>

        <div className="space-y-3">
          {[
            { checked: turnedOffLights, setter: setTurnedOffLights, emoji: '💡', label: 'Turned off lights when leaving rooms' },
            { checked: usedReusableItems, setter: setUsedReusableItems, emoji: '♻️', label: 'Used reusable items (bottle, cup, etc.)' },
            { checked: shorterShower, setter: setShorterShower, emoji: '🚿', label: 'Took a shorter shower' },
            { checked: airDriedClothes, setter: setAirDriedClothes, emoji: '👕', label: 'Air-dried clothes instead of dryer' },
          ].map(({ checked, setter, emoji, label }, index) => (
            <button
              key={index}
              onClick={() => setter(!checked)}
              className={`w-full p-4 rounded-2xl border-2 transition-all flex items-center gap-3 ${
                checked
                  ? 'bg-[#E8F5E9] border-[#66BB6A] shadow-md'
                  : 'bg-white border-gray-200 hover:border-[#66BB6A]'
              }`}
            >
              <div className="text-2xl">{emoji}</div>
              <div className="flex-1 text-left">
                <p className="text-sm text-[#1B5E20]">{label}</p>
              </div>
              {checked && <CheckCircle2 className="w-5 h-5 text-[#66BB6A]" />}
            </button>
          ))}
        </div>
      </div>

      {/* Plastic Tracking */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#FF7043] rounded-2xl flex items-center justify-center shadow-md">
            <ShoppingBag className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">🗑️ Single-Use Plastic</h3>
            <p className="text-sm text-[#424242]">Track plastic items used</p>
          </div>
        </div>

        <div className="grid sm:grid-cols-3 gap-4">
          <div>
            <label className="text-sm text-[#424242] mb-2 block">🧴 Bottles</label>
            <input
              type="number"
              min="0"
              value={plasticBottles}
              onChange={(e) => setPlasticBottles(parseInt(e.target.value) || 0)}
              className="w-full px-4 py-2 rounded-2xl border-2 border-gray-200 focus:border-[#FF7043] focus:outline-none"
            />
          </div>
          <div>
            <label className="text-sm text-[#424242] mb-2 block">📦 Packaging</label>
            <input
              type="number"
              min="0"
              value={plasticPackaging}
              onChange={(e) => setPlasticPackaging(parseInt(e.target.value) || 0)}
              className="w-full px-4 py-2 rounded-2xl border-2 border-gray-200 focus:border-[#FF7043] focus:outline-none"
            />
          </div>
          <div>
            <label className="text-sm text-[#424242] mb-2 block">🛍️ Bags</label>
            <input
              type="number"
              min="0"
              value={plasticBags}
              onChange={(e) => setPlasticBags(parseInt(e.target.value) || 0)}
              className="w-full px-4 py-2 rounded-2xl border-2 border-gray-200 focus:border-[#FF7043] focus:outline-none"
            />
          </div>
        </div>
      </div>

      {/* Plastic-Free Goals */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#26A69A] rounded-2xl flex items-center justify-center shadow-md">
            <Leaf className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">🚫 Plastic-Free Goals</h3>
            <p className="text-sm text-[#424242]">Did you avoid plastic today?</p>
          </div>
        </div>

        <div className="space-y-3">
          {[
            { checked: refusedStraw, setter: setRefusedStraw, emoji: '🥤', label: 'Refused plastic straw' },
            { checked: usedOwnBag, setter: setUsedOwnBag, emoji: '🛍️', label: 'Used own reusable bag' },
            { checked: choseNonPlastic, setter: setChoseNonPlastic, emoji: '✨', label: 'Chose non-plastic option' },
          ].map(({ checked, setter, emoji, label }, index) => (
            <button
              key={index}
              onClick={() => setter(!checked)}
              className={`w-full p-4 rounded-2xl border-2 transition-all flex items-center gap-3 ${
                checked
                  ? 'bg-[#E0F2F1] border-[#26A69A] shadow-md'
                  : 'bg-white border-gray-200 hover:border-[#26A69A]'
              }`}
            >
              <div className="text-2xl">{emoji}</div>
              <div className="flex-1 text-left">
                <p className="text-sm text-[#1B5E20]">{label}</p>
              </div>
              {checked && <CheckCircle2 className="w-5 h-5 text-[#26A69A]" />}
            </button>
          ))}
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
