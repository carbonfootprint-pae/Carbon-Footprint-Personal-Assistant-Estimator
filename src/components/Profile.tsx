import { useState } from 'react';
import type { UserProfile } from '../types';
import { User, MapPin, Car, Home, Utensils, Users, Save } from 'lucide-react';

interface ProfileProps {
  profile: UserProfile;
  onUpdate: (profile: UserProfile) => void;
}

export function Profile({ profile, onUpdate }: ProfileProps) {
  const [isEditing, setIsEditing] = useState(false);
  const [formData, setFormData] = useState(profile);

  const handleSave = () => {
    onUpdate(formData);
    setIsEditing(false);
  };

  const handleCancel = () => {
    setFormData(profile);
    setIsEditing(false);
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-3">
          <div className="w-12 h-12 bg-gradient-to-br from-[#A8E063] to-[#56AB2F] rounded-full flex items-center justify-center shadow-md">
            <User className="w-6 h-6 text-white" />
          </div>
          <div>
            <h1 className="text-[#1B5E20]">Profile Settings</h1>
            <p className="text-[#424242]">Manage your information and preferences</p>
          </div>
        </div>
        
        {!isEditing ? (
          <button
            onClick={() => setIsEditing(true)}
            className="px-4 py-2 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-2xl hover:shadow-lg transition-all hover-lift"
          >
            Edit Profile
          </button>
        ) : (
          <div className="flex gap-2">
            <button
              onClick={handleCancel}
              className="px-4 py-2 border-2 border-[#A8E063] text-[#1B5E20] rounded-2xl hover:bg-[#E8F5E9] transition-all"
            >
              Cancel
            </button>
            <button
              onClick={handleSave}
              className="px-4 py-2 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-2xl hover:shadow-lg flex items-center gap-2 transition-all hover-lift"
            >
              <Save className="w-4 h-4" />
              Save Changes
            </button>
          </div>
        )}
      </div>

      {/* Basic Information */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-2 mb-4">
          <MapPin className="w-5 h-5 text-[#56AB2F]" />
          <h2 className="text-[#1B5E20]">Basic Information</h2>
        </div>
        
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <label className="block text-sm text-gray-700 mb-2">Name</label>
            {isEditing ? (
              <input
                type="text"
                value={formData.name}
                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.name}</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Age</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.age}
                onChange={(e) => setFormData({ ...formData, age: parseInt(e.target.value) || 0 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.age}</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Country</label>
            {isEditing ? (
              <input
                type="text"
                value={formData.location.country}
                onChange={(e) => setFormData({ ...formData, location: { ...formData.location, country: e.target.value } })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.location.country}</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Region</label>
            {isEditing ? (
              <input
                type="text"
                value={formData.location.region}
                onChange={(e) => setFormData({ ...formData, location: { ...formData.location, region: e.target.value } })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.location.region}</p>
            )}
          </div>
        </div>
      </div>

      {/* Transportation */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-2 mb-4">
          <Car className="w-5 h-5 text-[#4FC3F7]" />
          <h2 className="text-[#1B5E20]">Transportation</h2>
        </div>
        
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <label className="block text-sm text-gray-700 mb-2">Car Type</label>
            {isEditing ? (
              <select
                value={formData.transportation.carType}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  transportation: { ...formData.transportation, carType: e.target.value as any }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="none">No car</option>
                <option value="electric">Electric</option>
                <option value="hybrid">Hybrid</option>
                <option value="petrol">Petrol/Gasoline</option>
                <option value="diesel">Diesel</option>
              </select>
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg capitalize">{profile.transportation.carType}</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Monthly Kilometers</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.transportation.monthlyKm}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  transportation: { ...formData.transportation, monthlyKm: parseInt(e.target.value) || 0 }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.transportation.monthlyKm} km</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Public Transit (hours/week)</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.transportation.publicTransitHours}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  transportation: { ...formData.transportation, publicTransitHours: parseInt(e.target.value) || 0 }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.transportation.publicTransitHours} hours</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Flights per Year</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.transportation.flightsPerYear}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  transportation: { ...formData.transportation, flightsPerYear: parseInt(e.target.value) || 0 }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.transportation.flightsPerYear} flights</p>
            )}
          </div>
        </div>
      </div>

      {/* Home Energy */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-2 mb-4">
          <Home className="w-5 h-5 text-[#FFB74D]" />
          <h2 className="text-[#1B5E20]">Home Energy</h2>
        </div>
        
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <label className="block text-sm text-gray-700 mb-2">Monthly Electricity (kWh)</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.homeEnergy.monthlyElectricity}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  homeEnergy: { ...formData.homeEnergy, monthlyElectricity: parseInt(e.target.value) || 0 }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.homeEnergy.monthlyElectricity} kWh</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Heating Source</label>
            {isEditing ? (
              <select
                value={formData.homeEnergy.heatingSource}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  homeEnergy: { ...formData.homeEnergy, heatingSource: e.target.value as any }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="electric">Electric</option>
                <option value="gas">Natural Gas</option>
                <option value="oil">Oil</option>
                <option value="heat-pump">Heat Pump</option>
                <option value="renewable">Renewable</option>
              </select>
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg capitalize">{profile.homeEnergy.heatingSource}</p>
            )}
          </div>
        </div>
      </div>

      {/* Diet */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-2 mb-4">
          <Utensils className="w-5 h-5 text-[#A8E063]" />
          <h2 className="text-[#1B5E20]">Dietary Habits</h2>
        </div>
        
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <label className="block text-sm text-gray-700 mb-2">Diet Type</label>
            {isEditing ? (
              <select
                value={formData.diet.type}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  diet: { ...formData.diet, type: e.target.value as any }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="omnivore">Omnivore</option>
                <option value="pescatarian">Pescatarian</option>
                <option value="vegetarian">Vegetarian</option>
                <option value="vegan">Vegan</option>
              </select>
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg capitalize">{profile.diet.type}</p>
            )}
          </div>

          <div>
            <label className="block text-sm text-gray-700 mb-2">Beef Meals per Week</label>
            {isEditing ? (
              <input
                type="number"
                value={formData.diet.beefMealsPerWeek}
                onChange={(e) => setFormData({ 
                  ...formData, 
                  diet: { ...formData.diet, beefMealsPerWeek: parseInt(e.target.value) || 0 }
                })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
            ) : (
              <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.diet.beefMealsPerWeek} meals</p>
            )}
          </div>
        </div>
      </div>

      {/* Household */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-2 mb-4">
          <Users className="w-5 h-5 text-[#56AB2F]" />
          <h2 className="text-[#1B5E20]">Household</h2>
        </div>
        
        <div className="max-w-sm">
          <label className="block text-sm text-gray-700 mb-2">Household Size</label>
          {isEditing ? (
            <input
              type="number"
              min="1"
              value={formData.householdSize}
              onChange={(e) => setFormData({ ...formData, householdSize: parseInt(e.target.value) || 1 })}
              className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
            />
          ) : (
            <p className="px-4 py-3 bg-gray-50 rounded-lg">{profile.householdSize} {profile.householdSize === 1 ? 'person' : 'people'}</p>
          )}
        </div>
      </div>
    </div>
  );
}