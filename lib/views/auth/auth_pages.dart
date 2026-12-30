import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Shared chrome for the three entry screens: back chevron on the left,
/// account avatar on the right, violet title.
class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 2),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Navigator.of(context).canPop()
                        ? () => Navigator.of(context).pop()
                        : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 22),
                    color: AppColors.ink,
                  ),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const Icon(
                    Icons.ios_share_rounded,
                    size: 19,
                    color: AppColors.inkSoft,
                  ),
                  const SizedBox(width: 10),
                  const Avatar(initials: 'YS', size: 34),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        Text(
          question,
          style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CityFooter extends StatelessWidget {
  const _CityFooter({this.prefix});

  final String? prefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        children: [
          if (prefix != null)
            Text(
              prefix!,
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          Text(
            'Tunis • Sousse • Sfax • Djerba • Bizerte',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingPage> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _openWithCategory(String categoryKey) {
    AppScope.of(context).events.setCategory(categoryKey);
    Nav.toShell(context, tab: 0);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final slides = state.events.featuredEvents;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: Column(
                  children: [
                    _BrandMark(),
                    SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'EventHub',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(width: 8),
                        Tag(label: 'TUNISIE', dense: true, solid: true),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 208,
                child: PageView.builder(
                  controller: _page,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _OnboardingSlide(event: slides[i]),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 6,
                      width: i == _index ? 20 : 6,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Découvrez les événements culturels et sportifs près de chez vous',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(height: 1.25),
              ),
              const SizedBox(height: 12),
              Text(
                'Rejoignez la communauté d\'amateurs de culture, de festivals '
                'et de sport à travers toute la Tunisie.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Tag(label: 'Théâtre & Danse', icon: Icons.theaters_rounded),
                  Tag(
                    label: 'Matchs & Tournois',
                    icon: Icons.sports_soccer_rounded,
                  ),
                  Tag(label: 'Expositions', icon: Icons.category_rounded),
                ],
              ),
              const SizedBox(height: 26),
              PrimaryButton(
                label: 'Se connecter',
                icon: Icons.login_rounded,
                onPressed: () => Nav.push(context, const LoginPage()),
              ),
              const SizedBox(height: 12),
              GhostButton(
                label: 'Créer un compte',
                icon: Icons.person_add_alt_1_rounded,
                onPressed: () => Nav.push(context, const RegisterPage()),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    AppScope.of(context).auth.signInAsGuest();
                    Nav.toShell(context);
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: const Text('Continuer en tant qu\'invité'),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Populaire près de chez vous',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              _QuickCategoryRow(onTap: (key) => _openWithCategory(key)),
              const _CityFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 78,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 66,
            width: 66,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              boxShadow: AppShadows.floating,
            ),
            child: const Icon(
              Icons.confirmation_number_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          Positioned(
            right: 2,
            top: 0,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 22,
              color: AppColors.gold.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCategoryRow extends StatelessWidget {
  const _QuickCategoryRow({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final picks = <(String, String, IconData)>[
      ('culturel', 'Culturel', Icons.theaters_rounded),
      ('sportif', 'Sportif', Icons.stadium_rounded),
      ('traditionel', 'Traditionnel', Icons.umbrella_rounded),
    ];
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: picks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (key, label, icon) = picks[i];
          return GestureDetector(
            onTap: () => onTap(key),
            child: Tag(label: label, icon: icon),
          );
        },
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.event});

  final AppEvent event;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => Nav.toEvent(context, event),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                EventHero(event: event, height: 130, badges: false),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Tag(
                    label: '${event.city} • ${event.venue}',
                    icon: Icons.place_rounded,
                    dense: true,
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Tag(
                    label: '+150 Événements',
                    dense: true,
                    solid: true,
                    foreground: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: Row(
              children: [
                const Avatar(initials: 'ER', size: 30),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        event.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const Tag(label: 'Live', icon: Icons.bolt_rounded, dense: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.popOnSuccess = false});

  /// Returns `true` to the page that asked for an account, instead of
  /// opening the home screen.
  final bool popOnSuccess;

  @override
  State<LoginPage> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(text: 'moomen@eventhub.tn');
  final _password = TextEditingController(text: 'eventhub2026');
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _switchTo(Widget page) async {
    final done = await Nav.push<bool>(context, page);
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final result = AppScope.of(context).auth
          .signIn(email: _email.text.trim(), password: _password.text);
      if (!result.isSuccess) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.error!)));
        return;
      }
      if (widget.popOnSuccess) {
        Navigator.of(context).pop(true);
        return;
      }
      Nav.toShell(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final highlight = state.events.upcomingEvents.isNotEmpty
        ? state.events.upcomingEvents.first
        : null;

    return _AuthScaffold(
      title: 'Connexion',
      children: [
        Text(
          'Ravi de vous revoir ! Accédez à vos billets réservés et découvrez '
          'le meilleur de la scène culturelle tunisienne.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        if (highlight != null)
          AppCard(
            onTap: () => Nav.toEvent(context, highlight),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: EventHero(event: highlight, height: 54, badges: false),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'VOS SORTIES PRÉFÉRÉES',
                        style: TextStyle(
                          fontSize: 9.5,
                          letterSpacing: 0.9,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        highlight.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Retrouvez vos e-billets instantanément',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 22),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel(label: 'Adresse Email', required: true),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: validateEmail,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 19),
                  hintText: 'nom@exemple.tn',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: FieldLabel(label: 'Mot de passe', required: true),
                  ),
                  TextButton(
                    onPressed: () =>
                        _toast('Un lien de réinitialisation a été envoyé.'),
                    child: const Text('Mot de passe oublié ?'),
                  ),
                ],
              ),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                validator: (v) =>
                    (v == null || v.length < 8) ? '8 caractères minimum' : null,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_rounded, size: 19),
                  hintText: '••••••••',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Se connecter',
                icon: Icons.login_rounded,
                loading: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const LabeledDivider(label: 'Ou continuer avec'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                label: '+216 Téléphone',
                icon: Icons.phone_iphone_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SocialButton(
                label: 'Google',
                icon: Icons.g_mobiledata_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AppCard(
          color: AppColors.primarySofter,
          border: Border.all(color: AppColors.hairline),
          child: Row(
            children: [
              const Icon(
                Icons.shield_rounded,
                color: AppColors.primary,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Billetterie 100% Officielle',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Paiements sécurisés via Konnect, GDA et cartes bancaires tunisiennes.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _FooterLink(
          question: 'Pas encore de compte ?',
          action: "S'inscrire",
          onTap: () =>
              _switchTo(RegisterPage(popOnSuccess: widget.popOnSuccess)),
        ),
        const _CityFooter(prefix: 'EventHub Tunisie'),
      ],
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      border: Border.all(color: AppColors.hairline),
      shadows: null,
      onTap: () => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('$label : démonstration, non connecté.')),
        ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.ink),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.popOnSuccess = false});

  /// Returns `true` to the page that asked for an account, instead of
  /// opening the home screen.
  final bool popOnSuccess;

  @override
  State<RegisterPage> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  UserRole _role = UserRole.attendee;
  bool _obscure = true;
  bool _accepted = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _switchTo(Widget page) async {
    final done = await Nav.push<bool>(context, page);
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_accepted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Acceptez les conditions pour continuer.'),
          ),
        );
      return;
    }
    setState(() => _busy = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final result = AppScope.of(context).auth.register(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        role: _role,
      );
      if (!result.isSuccess) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.error!)));
        return;
      }
      if (widget.popOnSuccess) {
        Navigator.of(context).pop(true);
        return;
      }
      Nav.toShell(context, tab: _role == UserRole.organizer ? 0 : 3);
    });
  }

  @override
  Widget build(BuildContext context) {
    final organizer = _role == UserRole.organizer;
    return _AuthScaffold(
      title: 'Inscription',
      children: [
        Text(
          'Rejoignez EventHub et vibrez au rythme des événements culturels '
          'et sportifs en Tunisie.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        _RoleToggle(
          value: _role,
          onChanged: (role) => setState(() => _role = role),
        ),
        const SizedBox(height: 12),
        AppCard(
          color: AppColors.primarySofter,
          border: Border.all(color: AppColors.hairline),
          shadows: null,
          child: Row(
            children: [
              Icon(
                organizer
                    ? Icons.storefront_rounded
                    : Icons.local_activity_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  organizer
                      ? 'Créez vos événements, suivez vos ventes et encaissez '
                            'directement sur votre compte EventHub Pro.'
                      : 'Réservez vos billets officiels pour les festivals de '
                            'Carthage, pièces de théâtre et matchs au Stade de Radès.',
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel(label: 'Nom complet', required: true),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Indiquez votre nom complet'
                    : null,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_rounded, size: 19),
                  hintText: 'Ex: Yassine Ben Salem',
                ),
              ),
              const SizedBox(height: 16),
              const FieldLabel(label: 'Adresse email', required: true),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: validateEmail,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 19),
                  hintText: 'nom@exemple.tn',
                ),
              ),
              const SizedBox(height: 16),
              const FieldLabel(
                label: 'Mot de passe',
                required: true,
                hint: '8 car. minimum',
              ),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                validator: (v) =>
                    (v == null || v.length < 8) ? '8 caractères minimum' : null,
                onChanged: (_) => _form.currentState?.validate(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_rounded, size: 19),
                  hintText: '••••••••',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const FieldLabel(
                label: 'Confirmer le mot de passe',
                required: true,
              ),
              TextFormField(
                controller: _confirm,
                obscureText: _obscure,
                validator: (v) =>
                    v != _password.text ? 'Les mots de passe diffèrent' : null,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.lock_reset_rounded, size: 19),
                  hintText: '••••••••',
                ),
              ),
              const SizedBox(height: 14),
              _CguCheckbox(
                checked: _accepted,
                onChanged: (v) => setState(() => _accepted = v),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: "S'inscrire",
                icon: Icons.arrow_forward_rounded,
                loading: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const LabeledDivider(label: "Ou s'inscrire avec"),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                label: 'Google',
                icon: Icons.g_mobiledata_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SocialButton(
                label: '+216 Téléphone',
                icon: Icons.phone_iphone_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _FooterLink(
          question: 'Déjà inscrit ?',
          action: 'Se connecter',
          onTap: () => _switchTo(LoginPage(popOnSuccess: widget.popOnSuccess)),
        ),
        const _CityFooter(),
      ],
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.value, required this.onChanged});

  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          for (final entry in const {
            UserRole.attendee: ('Utilisateur', Icons.person_rounded),
            UserRole.organizer: ('Organisateur', Icons.storefront_rounded),
          }.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: value == entry.key
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        entry.value.$2,
                        size: 16,
                        color: value == entry.key
                            ? Colors.white
                            : AppColors.inkSoft,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          entry.value.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: value == entry.key
                                ? Colors.white
                                : AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CguCheckbox extends StatelessWidget {
  const _CguCheckbox({required this.checked, required this.onChanged});

  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!checked),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(top: 1),
            height: 20,
            width: 20,
            decoration: BoxDecoration(
              color: checked ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: checked ? AppColors.primary : AppColors.hairline,
                width: 1.6,
              ),
            ),
            child: checked
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.inkSoft,
                ),
                children: const [
                  TextSpan(text: "J'accepte les "),
                  TextSpan(
                    text: 'Conditions Générales d\'Utilisation',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  TextSpan(text: ' et la '),
                  TextSpan(
                    text: 'politique de confidentialité',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  TextSpan(text: " d'EventHub Tunisie."),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'L\'adresse email est requise';
  if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$').hasMatch(email)) {
    return 'Adresse email invalide';
  }
  return null;
}
