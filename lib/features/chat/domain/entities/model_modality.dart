/// Tipos de entrada que um modelo aceita, como a OpenRouter informa em
/// `architecture.input_modalities`.
enum ModelModality {
  text,
  image,
  video,
  audio,
  file;

  /// Converte o valor da API; desconhecidos viram `null` e são ignorados.
  static ModelModality? tryParse(String value) {
    for (final modality in values) {
      if (modality.name == value) return modality;
    }
    return null;
  }
}
