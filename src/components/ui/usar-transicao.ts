"use client";

import { useCallback, useEffect, useRef, useState } from "react";

/*
 * Abrir e fechar com transição, para elementos que o React monta e desmonta
 * (modal, dropdown). Resolve os dois problemas clássicos:
 *
 * 1. ABRIR — um elemento que já nasce no estado final não tem transição: o
 *    navegador precisa pintar o estado de repouso ao menos uma vez antes.
 *    Por isso `is-open` entra no frame seguinte à montagem.
 *
 * 2. FECHAR — se o React desmonta na hora do clique, a animação de saída não
 *    chega a rodar. Por isso `fechar()` marca `is-closing`, espera a duração
 *    do fechamento e só então avisa quem controla o estado.
 *
 * As durações batem com os tokens do globals.css (abrir 250ms, fechar 150ms).
 */
export function useAbrirFechar(aoFechar: () => void, duracaoFechamento = 150) {
  const [aberto, setAberto] = useState(false);
  const [fechando, setFechando] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    const id = requestAnimationFrame(() => setAberto(true));
    return () => {
      cancelAnimationFrame(id);
      if (timer.current) clearTimeout(timer.current);
    };
  }, []);

  const fechar = useCallback(() => {
    // segundo clique durante o fechamento não reinicia a contagem
    if (timer.current) return;
    setFechando(true);
    timer.current = setTimeout(aoFechar, duracaoFechamento);
  }, [aoFechar, duracaoFechamento]);

  return {
    /** "is-open" | "is-closing" | "" — entra junto da classe .t-* do elemento */
    estado: fechando ? "is-closing" : aberto ? "is-open" : "",
    fechar,
    fechando,
  };
}
