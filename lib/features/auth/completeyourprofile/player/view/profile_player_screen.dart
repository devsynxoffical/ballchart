import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:provider/provider.dart';

import '../../../../../core/widgets/completeProfile_Player/ExperienceSelector.dart';
import '../../../../../core/widgets/completeProfile_Player/selectable_goal_tile.dart';
import '../../../../../routes/routes_names.dart';
import '../../viewmodel/profile_setup_viewmodel.dart';

class CompleteProfilePlayerScreen extends StatefulWidget {
  const CompleteProfilePlayerScreen({super.key});

  @override
  State<CompleteProfilePlayerScreen> createState() => _ProfilePlayerScreenState();
}

class _ProfilePlayerScreenState extends State<CompleteProfilePlayerScreen> {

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
                    'Your coach sees this on your player page.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.45),
                  ),

                  const SizedBox(height: 30),

                  /// Position
                  _label('Position'),
                  _dropdown(
                    value: vm.position,
                    hint: 'Select your position',
                    items: const ['Point Guard', 'Shooting Guard', 'Small Forward', 'Power Forward', 'Center'],
                    onChanged: (v) => vm.position = v,
                  ),

                  const SizedBox(height: 20),

                  /// Age Range
                  _label('Age range'),
                  _dropdown(
                    value: vm.ageRange,
                    hint: 'Select age range',
                    items: const ['10 - 15', '15 - 20', '20+'],
                    onChanged: (v) => vm.ageRange = v,
                  ),

                  const SizedBox(height: 20),

                  /// Experience
                  _label('Experience'),
                  ExperienceSelector(
                    selected: vm.playerExperienceLevel ?? '',
                    onSelect: (v) => vm.playerExperienceLevel = v,
                  ),

                  const SizedBox(height: 24),

                  /// Goals
                  _label('Goals (optional)'),
                  _goal('Improve Shooting', vm),
                  _goal('Build Stamina', vm),
                  _goal('Mental Toughness', vm),
                  _goal('Teamwork', vm),
                  _goal('Leadership', vm),

                  const SizedBox(height: 20),

                  /// Additional Goals
                  _label('Your own goals (optional)'),
                  TextField(
                    controller: vm.playerAdditionalGoalsController,
                    maxLines: 4,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText:
                      'Hit 40% from three',),
                  ),

                  const SizedBox(height: 30),

                  /// Button
                  vm.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => vm.completePlayerProfile(context),
                      child: Text('Save and continue'),),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Helpers
  Widget _label(String text) => SectionHeader(text);

  Widget _dropdown({
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? value,
  }) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: value,
      dropdownColor: AppColors.surface,
      decoration: InputDecoration(),
      hint: Text(hint),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _goal(String title, ProfileSetupViewmodel vm) {
    final selected = vm.goals.contains(title);
    return SelectableGoalTile(
      title: title,
      selected: selected,
      onTap: () => vm.toggleGoal(title),
    );
  }
}
