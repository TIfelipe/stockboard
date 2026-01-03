# 📦 StockBoard - Gestão Inteligente de Estoque

O **StockBoard** é uma aplicação desenvolvida em **Flutter** integrada ao **Firebase**, projetada para oferecer controle total sobre inventários com foco em segurança de dados e auditabilidade.

## 🚀 Funcionalidades Principais

- **Autenticação Segura:** Login e cadastro via E-mail/Senha (Firebase Auth).
- **Controle de Estoque:** Entradas e saídas de produtos com atualização em tempo real (Realtime).
- **Lixeira Lógica (Soft Delete):** Itens excluídos não são apagados imediatamente. Eles são movidos para uma coleção de segurança por 30 dias, permitindo restauração.
- **Auditoria (Rastreabilidade):** Sistema de logs que grava automaticamente o usuário responsável por cada movimentação de estoque.
- **Filtros Dinâmicos:** Organização de produtos por categorias criadas pelo usuário.

## 🛠 Tecnologias Utilizadas

- **Frontend:** Flutter (Dart), Material Design 3.
- **Backend (BaaS):** Google Firebase.
- **Banco de Dados:** Cloud Firestore (NoSQL).
- **Autenticação:** Firebase Authentication.

## 🧠 Lógica e Aprendizados

Durante o desenvolvimento, o foco principal foi a **integridade dos dados**:

1.  **Estrutura NoSQL:** O banco foi modelado para separar `produtos`, `historico` e `lixeira` em coleções distintas, otimizando a leitura.
2.  **Segurança:** O app atua com um "Gatekeeper" (Porteiro) no `main.dart`, verificando o estado da sessão antes de permitir acesso às rotas internas.
3.  **Auditoria:** Foi implementada uma função de log no background que intercepta as ações de CRUD e salva um registro imutável no banco para fins de auditoria futura.

## 📸 Screenshots

*(Aqui você pode colocar prints da tela de Login, da Home e do Histórico)*

## 🔧 Como rodar o projeto

1. Clone este repositório.
2. Instale as dependências:
   ```bash
   flutter pub get