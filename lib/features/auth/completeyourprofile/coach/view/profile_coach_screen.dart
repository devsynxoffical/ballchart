import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/colors.dart';
import '../../../../../core/widgets/completeProfile_Coach/selectable_chip.dart';
import '../../../../../core/widgets/completeProfile_Coach/selectable_tile.dart';
import '../../../../../core/widgets/custom_button.dart';
import '../../../../../routes/routes_names.dart';
import '../../viewmodel/profile_setup_viewmodel.dart';

class CompleteProfileScreenCoach extends StatefulWidget {
  const CompleteProfileScreenCoach({super.key});

  @override
  State<CompleteProfileScreenCoach> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreenCoach> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Consumer<ProfileSetupViewmodel>(
            builder: (context, vm, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set up your profile',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'A few details about your coaching.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.45),
                  ),

                  const SizedBox(height: 30),

                  // Experience Level
                  SectionHeader('Experience'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: vm.experienceLevel,
                    hint: Text(
                      'Select experience level',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    dropdownColor: AppColors.surface,
                    decoration: InputDecoration(),
                    items: const [
                      DropdownMenuItem(value: '1-3 Years', child: Text('1 - 3 years')),
                      DropdownMenuItem(value: '4-7 Years', child: Text('4 - 7 years')),
                      DropdownMenuItem(value: '8+ Years', child: Text('8+ years')),
                    ],
                    onChanged: (value) => vm.experienceLevel = value,
                  ),

                  const SizedBox(height: 24),

                  // Sports
                  SectionHeader('Sports you coach'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _sport('Basketball', Icons.sports_basketball, vm),
                      _sport('Volleyball', Icons.sports_volleyball, vm),
                      _sport('Cricket', Icons.sports_cricket, vm),
                      _sport('Baseball', Icons.sports_baseball, vm),
                      _sport('Tennis', Icons.sports_tennis, vm),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Achievements
                  SectionHeader('Achievements (optional)'),
                  const SizedBox(height: 12),
                  _achievement('Certified Coach', vm),
                  _achievement('National Champion', vm),
                  _achievement('Regional Champion', vm),
                  _achievement('Youth Development Specialist', vm),
                  _achievement('Advanced Training Certificate', vm),

                  const SizedBox(height: 20),

                  // Additional
                  SectionHeader('Anything else? (optional)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: vm.coachAdditionalController,
                    maxLines: 4,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Led the U16s to a state title',),
                  ),

                  const SizedBox(height: 30),

                  vm.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : CustomButton(
                          text: 'Save and continue',
                          onPressed: () => vm.completeCoachProfile(context),
                        ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _sport(String label, IconData icon, ProfileSetupViewmodel vm) {
    final selected = vm.sports.contains(label);
    return SelectableChip(
      label: label,
      icon: icon,
      selected: selected,
      onTap: () => vm.toggleSport(label),
    );
  }

  Widget _achievement(String title, ProfileSetupViewmodel vm) {
    final selected = vm.achievements.contains(title);
    return SelectableTile(
      title: title,
      selected: selected,
      onTap: () => vm.toggleAchievement(title),
    );
  }
}
