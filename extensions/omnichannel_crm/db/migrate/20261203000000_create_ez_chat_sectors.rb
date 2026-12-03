# The sectors (departments) used by the flows brought from ez.chat. In
# AlvoChat a sector is a team: conversations are transferred to it from the
# conversation sidebar and the flows' "transfer to sector" blocks find it by
# name. Creates the missing ones in every account; existing teams with the same
# name (ignoring case and accents) are kept as they are.
class CreateEzChatSectors < ActiveRecord::Migration[7.1]
  SECTORS = [
    'Comercial',
    'Financeiro',
    'Transporte',
    'Vendas',
    'Vendas - Alvorada',
    'Vendas - Grandes Contas',
    'Vendas - Internas I DF',
    'Vendas - Internas II DF',
    'Vendas - Internas III DF',
    'Vendas - Internas IV DF',
    'Vendas - Internas V DF',
    'Vendas - Marketplace',
    'Vendas - Show Room'
  ].freeze

  def up
    Account.find_each do |account|
      existing = account.teams.pluck(:name).map { |name| comparable(name) }
      SECTORS.reject { |name| existing.include?(comparable(name)) }.each do |name|
        account.teams.create!(name: name, description: 'Setor do atendimento', allow_auto_assign: true)
      end
    end
  end

  def down
    # Teams may already hold conversations and members; they are kept.
  end

  private

  def comparable(name)
    ActiveSupport::Inflector.transliterate(name.to_s).downcase.gsub(/[^a-z0-9]+/, ' ').strip
  end
end
