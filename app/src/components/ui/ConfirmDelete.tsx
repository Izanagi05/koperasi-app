import Modal from "./Modal";
import Button from "./Button";

export default function ConfirmDelete({ title, onClose, onConfirm }: { title: string; onClose: () => void; onConfirm: () => void }) {
  return (
    <Modal title={title} onClose={onClose}
      footer={<><Button variant="secondary" onClick={onClose}>Batal</Button><Button variant="danger" onClick={onConfirm}>Ya, Hapus</Button></>}>
      <p className="text-sm text-slate-600">Data akan dihapus permanen dan tindakan ini tercatat di log audit.</p>
    </Modal>
  );
}
