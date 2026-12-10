import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../core/supabase_config.dart';
import '../../widgets/banner_alerta.dart';
import '../../widgets/shell_layout.dart';

class PaginaResetarSenha extends StatefulWidget {
  final Function(String) onNavegar;
  const PaginaResetarSenha({super.key, required this.onNavegar});
  @override
  State<PaginaResetarSenha> createState() => _PaginaResetarSenhaState();
}

class _PaginaResetarSenhaState extends State<PaginaResetarSenha> {
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _conf = TextEditingController();

  bool _verAtual = false;
  bool _verNova = false;
  bool _verConf = false;

  String? _erro;
  String? _sucesso;
  bool _salvando = false;
  String _ultimoAcesso = '';

  // Requisitos da nova senha.
  bool get _tem6 => _nova.text.length >= 6;
  bool get _temMin => RegExp(r'[a-z]').hasMatch(_nova.text);
  bool get _temMai => RegExp(r'[A-Z]').hasMatch(_nova.text);
  bool get _temEsp => RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(_nova.text);
  bool get _confere => _conf.text.isNotEmpty && _conf.text == _nova.text;

  @override
  void initState() {
    super.initState();
    _carregarUltimoAcesso();
  }

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _conf.dispose();
    super.dispose();
  }

  Future<void> _carregarUltimoAcesso() async {
    try {
      final r = await supabase
          .from('usuarios_sistema')
          .select('data_ultimo_acesso')
          .eq('id_usuario', state.idUsuario!)
          .maybeSingle();
      final v = r?['data_ultimo_acesso'];
      if (v == null || !mounted) return;
      // O banco guarda e mostra no horário de Brasília.
      final bruto = DateTime.parse(v.toString());
      final utc = bruto.isUtc
          ? bruto
          : DateTime.utc(bruto.year, bruto.month, bruto.day, bruto.hour, bruto.minute, bruto.second);
      final d = utc.subtract(const Duration(hours: 3));
      String dois(int n) => n.toString().padLeft(2, '0');
      setState(() => _ultimoAcesso =
          '${dois(d.day)}/${dois(d.month)}/${d.year} ${dois(d.hour)}:${dois(d.minute)}');
    } catch (_) {}
  }

  Future<void> _salvar() async {
    setState(() { _erro = null; _sucesso = null; });
    if (_atual.text.isEmpty || _nova.text.isEmpty || _conf.text.isEmpty) {
      setState(() => _erro = 'Preencha todos os campos.');
      return;
    }
    if (!(_tem6 && _temMin && _temMai && _temEsp)) {
      setState(() => _erro = 'A nova senha não atende aos requisitos.');
      return;
    }
    if (_nova.text != _conf.text) {
      setState(() => _erro = 'A confirmação da senha não coincide.');
      return;
    }
    setState(() => _salvando = true);
    final res = await state.alterarSenha(_atual.text, _nova.text);
    if (!mounted) return;
    setState(() {
      _salvando = false;
      if (res != null) {
        _erro = res;
      } else {
        _sucesso = 'Senha alterada com sucesso!';
        _atual.clear();
        _nova.clear();
        _conf.clear();
        _verAtual = false;
        _verNova = false;
        _verConf = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ShellLayout(
      rotaAtiva: '/resetar-senha', titulo: 'Alterar Senha',
      subtitulo: 'Mantenha sua senha segura',
      icone: Icons.key, onNavegar: widget.onNavegar,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _barraUsuario(),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cartao(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(color: const Color(0xFFE3EEFC), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.key, size: 20, color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Preencha os campos abaixo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                              SizedBox(height: 2),
                              Text('Use uma senha que você não usa em outros lugares.', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (_erro != null) BannerAlerta(texto: _erro!),
                    if (_sucesso != null) BannerAlerta(texto: _sucesso!, sucesso: true),

                    _rotulo('Senha Atual'),
                    _campo(_atual, Icons.lock_outline, 'Digite sua senha atual', _verAtual, () => setState(() => _verAtual = !_verAtual)),
                    const SizedBox(height: 18),

                    _rotulo('Nova Senha'),
                    _campo(_nova, Icons.vpn_key_outlined, 'Crie uma senha forte', _verNova, () => setState(() => _verNova = !_verNova)),
                    const SizedBox(height: 12),
                    if (_nova.text.isNotEmpty) _forca(),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFF7F9FD), borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _req('6+ caracteres', _tem6),
                              const SizedBox(height: 8),
                              _req('Letra minúscula', _temMin),
                            ],
                          )),
                          const SizedBox(width: 8),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _req('Letra maiúscula', _temMai),
                              const SizedBox(height: 8),
                              _req('Caractere especial', _temEsp),
                            ],
                          )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    _rotulo('Confirmar Nova Senha'),
                    _campo(_conf, Icons.verified_user_outlined, 'Digite novamente a nova senha', _verConf, () => setState(() => _verConf = !_verConf)),
                    const SizedBox(height: 10),
                    _req(_confere ? 'As senhas coincidem' : 'As senhas devem coincidir', _confere),
                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: ElevatedButton.icon(
                            onPressed: _salvando ? null : _salvar,
                            icon: _salvando
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.save, size: 18),
                            label: Text(_salvando ? 'Salvando...' : 'Alterar Senha'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: OutlinedButton.icon(
                            onPressed: () => widget.onNavegar('/dashboard'),
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Cancelar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textBody,
                              side: const BorderSide(color: Color(0xFFDDE6F3), width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_outlined, size: 14, color: AppColors.textMuted),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Sua senha é armazenada de forma criptografada.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  
  BoxDecoration _cartao() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: const Color(0xFFE6ECF5)),
    boxShadow: [
      BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
    ],
  );

  /// Perfil
  Widget _barraUsuario() {
    final nome = state.nomeUsuario;
    final inicial = nome.isNotEmpty ? nome[0].toUpperCase() : '?';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFE3EEFC),
                child: Text(inicial, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                    const SizedBox(height: 2),
                    Text(state.emailUsuario, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _chip(Icons.manage_accounts, state.tipoUsuarioFormatado),
              if (_ultimoAcesso.isNotEmpty) _chip(Icons.schedule, 'Último acesso: $_ultimoAcesso'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icone, String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFFEEF4FD), borderRadius: BorderRadius.circular(60)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(texto, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
        ),
      ],
    ),
  );

  Widget _rotulo(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(texto, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textDark)),
  );

  OutlineInputBorder _borda(Color cor, [double largura = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: cor, width: largura),
  );

  Widget _campo(TextEditingController c, IconData prefixo, String dica, bool visivel, VoidCallback alternar) => TextField(
    controller: c,
    obscureText: !visivel,
    onChanged: (_) => setState(() {}),
    style: const TextStyle(fontSize: 15, color: AppColors.textDark),
    decoration: InputDecoration(
      hintText: dica,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF5F8FD),
      prefixIcon: Icon(prefixo, size: 20, color: AppColors.primary),
      suffixIcon: IconButton(
        icon: Icon(visivel ? Icons.visibility_off : Icons.visibility, size: 20, color: AppColors.textMuted),
        onPressed: alternar,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _borda(const Color(0xFFDDE6F3)),
      enabledBorder: _borda(const Color(0xFFDDE6F3)),
      focusedBorder: _borda(AppColors.primary, 1.8),
    ),
  );

  /// Senha Fraca / Média / Forte.
  Widget _forca() {
    final n = [_tem6, _temMin, _temMai, _temEsp].where((e) => e).length;
    final cor = n <= 2 ? AppColors.danger : (n == 3 ? const Color(0xFFF59E0B) : AppColors.success);
    final texto = n <= 2 ? 'Fraca' : (n == 3 ? 'Média' : 'Forte');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < 4; i++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: i < n ? cor : const Color(0xFFE6ECF5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Força da senha: $texto', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cor)),
        const SizedBox(height: 12),
      ],
    );
  }

  /// Caixinha de sucesso 
  Widget _req(String texto, bool ok) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ok
          ? const Icon(Icons.check_circle, size: 16, color: AppColors.success)
          : SizedBox(
              width: 16, height: 16,
              child: Center(
                child: Container(
                  width: 10, height: 10,
                  decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                ),
              ),
            ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(texto, style: TextStyle(fontSize: 13, color: ok ? AppColors.successText : AppColors.textMuted)),
      ),
    ],
  );
}