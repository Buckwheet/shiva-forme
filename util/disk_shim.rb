# Olib's top-level Disk hides Lich::Gemstone::Disk; eloot calls Disk.mine (shiva-forme #34)
if defined?(::Disk) && defined?(::Lich::Gemstone::Disk) && !::Disk.respond_to?(:mine)
  ::Disk.define_singleton_method(:mine) { ::Lich::Gemstone::Disk.mine }
end
