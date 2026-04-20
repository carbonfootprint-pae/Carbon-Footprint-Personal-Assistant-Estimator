import { Lightbulb, Car, Home, Utensils, ArrowRight, Target } from 'lucide-react';
import type { UserProfile } from '../types';
import { generateTop3Recommendations, generateWeeklyInsight } from '../utils/recommendations';

interface TipsProps {
  profile: UserProfile;
  currentEmissions: {
    transportation: number;
    homeEnergy: number;
    food: number;
    total: number;
  };
}

export function Tips({ profile, currentEmissions }: TipsProps) {
  // Generate top 3 recommendations and weekly insight
  const top3Recommendations = generateTop3Recommendations(profile, currentEmissions);
  const weeklyInsight = generateWeeklyInsight(profile, currentEmissions);

  const getCategoryIcon = (category: string) => {
    switch (category) {
      case 'transport':
        return <Car className="w-5 h-5" />;
      case 'energy':
        return <Home className="w-5 h-5" />;
      case 'diet':
        return <Utensils className="w-5 h-5" />;
      default:
        return <Lightbulb className="w-5 h-5" />;
    }
  };

  const getCategoryColor = (category: string) => {
    switch (category) {
      case 'transport':
        return 'bg-[#E1F5FE] border-[#4FC3F7]';
      case 'energy':
        return 'bg-[#FFF3E0] border-[#FFB74D]';
      case 'diet':
        return 'bg-[#E8F5E9] border-[#A8E063]';
      default:
        return 'bg-gray-100 border-gray-200';
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center gap-3">
        <div className="w-12 h-12 bg-gradient-to-br from-[#FFF9C4] to-[#F9E79F] rounded-full flex items-center justify-center shadow-md">
          <Lightbulb className="w-6 h-6 text-[#F57C00]" />
        </div>
        <div>
          <h2 className="text-[#1B5E20]">Your Action Plan</h2>
          <p className="text-[#424242]">Top 3 ways to reduce your carbon footprint</p>
        </div>
      </div>

      {/* Weekly Insight */}
      <div className="bg-gradient-to-r from-[#FFF9C4] to-[#F9E79F] rounded-3xl p-6 shadow-lg hover-lift border-2 border-[#F57C00]">
        <div className="flex items-center gap-3">
          <div className="text-4xl">{weeklyInsight.emoji}</div>
          <div className="flex-1">
            <p className="text-sm text-[#1B5E20] opacity-75 uppercase tracking-wide">This Week's Insight</p>
            <p className="text-lg text-[#1B5E20] mt-1">{weeklyInsight.message}</p>
          </div>
        </div>
      </div>

      {/* Top 3 Recommendations */}
      <div className="space-y-4">
        {top3Recommendations.map((rec, index) => (
          <div
            key={rec.id}
            className={`backdrop-blur-sm rounded-3xl p-8 shadow-lg hover-lift border-2 ${getCategoryColor(rec.category)}`}
          >
            <div className="flex items-start justify-between gap-6">
              <div className="flex items-start gap-6 flex-1">
                <div className="text-6xl">{rec.emoji}</div>
                
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-2">
                    <span className="bg-white/50 px-3 py-1 rounded-full text-xs text-[#1B5E20] uppercase tracking-wide">
                      {rec.category === 'transport' ? 'Transportation' : rec.category}
                    </span>
                    <span className="text-2xl text-[#1B5E20]">#{index + 1}</span>
                  </div>
                  
                  <h3 className="text-2xl text-[#1B5E20] mb-3">{rec.action}</h3>
                  
                  <div className="inline-flex items-center gap-2 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white px-6 py-3 rounded-2xl shadow-md">
                    <Target className="w-5 h-5" />
                    <span className="text-lg">Save {rec.savings} kg CO₂/month</span>
                  </div>
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Total Impact */}
      <div className="bg-gradient-to-br from-[#A8E063] to-[#56AB2F] rounded-3xl p-8 text-white shadow-xl hover-lift">
        <div className="text-center">
          <p className="text-sm opacity-75 uppercase tracking-wide">Total Potential Impact</p>
          <div className="text-6xl mt-4 mb-2">
            {top3Recommendations.reduce((sum, rec) => sum + rec.savings, 0)}
          </div>
          <p className="text-xl opacity-90">kg CO₂ saved per month</p>
          <p className="text-sm mt-4 opacity-75">
            That's {Math.round((top3Recommendations.reduce((sum, rec) => sum + rec.savings, 0) / currentEmissions.total) * 100)}% 
            of your current footprint!
          </p>
        </div>
      </div>

      {/* Quick Win Tips */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-8 shadow-lg">
        <h3 className="flex items-center gap-2 text-[#1B5E20] mb-6">
          <span>✨</span>
          Additional Quick Wins
        </h3>
        <div className="grid sm:grid-cols-2 gap-4">
          <div className="p-4 bg-[#E8F5E9] rounded-2xl border border-[#A8E063]">
            <p className="text-[#1B5E20]">🔌 Unplug devices when not in use</p>
            <p className="text-xs text-[#424242] mt-1">Saves ~5-10% on electricity</p>
          </div>
          <div className="p-4 bg-[#E1F5FE] rounded-2xl border border-[#4FC3F7]">
            <p className="text-[#1B5E20]">🚴 Combine errands into one trip</p>
            <p className="text-xs text-[#424242] mt-1">Reduces fuel consumption</p>
          </div>
          <div className="p-4 bg-[#FFF3E0] rounded-2xl border border-[#FFB74D]">
            <p className="text-[#1B5E20]">🌡️ Lower thermostat by 1°C</p>
            <p className="text-xs text-[#424242] mt-1">Cuts heating by ~10%</p>
          </div>
          <div className="p-4 bg-[#E8F5E9] rounded-2xl border border-[#A8E063]">
            <p className="text-[#1B5E20]">🛒 Buy local & seasonal produce</p>
            <p className="text-xs text-[#424242] mt-1">Reduces food miles</p>
          </div>
        </div>
      </div>
    </div>
  );
}