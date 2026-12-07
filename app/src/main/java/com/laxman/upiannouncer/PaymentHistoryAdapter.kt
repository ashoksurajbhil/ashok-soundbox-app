package com.laxman.upiannouncer

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.RecyclerView
import com.laxman.upiannouncer.databinding.ItemPaymentHistoryBinding

/**
 * RecyclerView adapter displaying recent UPI and Bank SMS payments with tap-to-replay voice support.
 */
class PaymentHistoryAdapter(
    private val onReplayClick: (PaymentRecord) -> Unit
) : RecyclerView.Adapter<PaymentHistoryAdapter.PaymentViewHolder>() {

    private val items = mutableListOf<PaymentRecord>()

    fun submitList(records: List<PaymentRecord>) {
        items.clear()
        items.addAll(records)
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): PaymentViewHolder {
        val binding = ItemPaymentHistoryBinding.inflate(
            LayoutInflater.from(parent.context),
            parent,
            false
        )
        return PaymentViewHolder(binding)
    }

    override fun onBindViewHolder(holder: PaymentViewHolder, position: Int) {
        holder.bind(items[position])
    }

    override fun getItemCount(): Int = items.size

    inner class PaymentViewHolder(
        private val binding: ItemPaymentHistoryBinding
    ) : RecyclerView.ViewHolder(binding.root) {

        fun bind(record: PaymentRecord) {
            binding.tvSenderName.text = record.sender
            binding.tvGatewayAndTime.text = "${record.gateway} · ${record.timeDisplay}"
            binding.tvAmount.text = "+${HindiTimeFormatter.formatAmountForDisplay(record.amount)}"
            binding.root.setOnClickListener {
                onReplayClick(record)
            }
        }
    }
}
